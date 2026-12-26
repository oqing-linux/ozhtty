#!/bin/bash
# ozhtty one-shot build: pristine kernel source tree -> patched tree
# -> kernel -> translation LKM -> bootable test ISO / .deb packages.
#
# Like the cjktty-patches repo, this project ships patches only. Download the
# kernel yourself (kernel.org linux-<version>.tar.xz, see SHA256s in the error
# message below) and unpack it; nothing is downloaded for you.
#
# Supported kernel series (auto-detected from patches/series/):
#   6.12.x, 6.18.x, 7.3.x
#
# Usage: ./build.sh [target]
#   patch   apply the ozhtty patch set to the pristine tree
#   config  x86_64_defconfig + source/kernel/configs/ozhtty.config
#   kernel  compile bzImage + modules (implies patch, config)
#   lkm     compile the translation module ozhtty_i18n.ko (needs kernel)
#   iso     Ventoy-bootable TTY test ISO (needs lkm)
#   deb     linux-image/headers/libc-dev packages (needs lkm)
#   test    matcher unit tests (no kernel tree needed)
#   all     patch + config + kernel + lkm + iso   <- default
#
# The kernel tree is located from TREE=DIR, or KVER=X.Y.Z (expects
# source/kernel/tree/linux-X.Y.Z), or auto-detected as the highest numbered
# source/kernel/tree/linux-* tree present.
#
# Everything lands under source/kernel/tree/ (git-ignored):
#   source/kernel/tree/linux-<ver>/              patched, built kernel tree
#   source/kernel/tree/ozhtty-<ver>-ttytest.iso   test ISO
#   source/kernel/tree/*.deb                     packages
#
# Optional environment:
#   JOBS=N        parallel jobs (default: nproc)
#   TREE=DIR      kernel tree location
#   KVER=X.Y.Z    kernel version (default: detected from TREE)
#   OUT=DIR       output directory   (default: source/kernel/tree)
set -eu

ROOT=$(cd "$(dirname "$0")" && pwd)
OUT=${OUT:-$ROOT/source/kernel/tree}
JOBS=${JOBS:-$(nproc)}
TARGET=${1:-all}

if [ -n "${TREE:-}" ]; then
	:
elif [ -n "${KVER:-}" ]; then
	TREE="$ROOT/source/kernel/tree/linux-$KVER"
else
	TREE=""
	for d in "$ROOT"/source/kernel/tree/linux-*/; do
		[ -f "${d}Makefile" ] && TREE="$d"
	done
	if [ -n "$TREE" ]; then
		# pick the highest version (sort -V) among present trees
		TREE="$ROOT/source/kernel/tree/$(for d in "$ROOT"/source/kernel/tree/linux-*/; do
			[ -f "${d}Makefile" ] && basename "${d%/}"
		done | sort -V | tail -1)"
	fi
fi

if [ -z "${TREE:-}" ] || [ ! -f "$TREE/Makefile" ]; then
	cat >&2 <<EOT
ERROR: no pristine kernel source tree found
       Get the kernel yourself, e.g.:
         wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-<version>.tar.xz
         echo "<sha256>  linux-<version>.tar.xz" | sha256sum -c
         tar xf linux-<version>.tar.xz -C $OUT/
       or point TREE= at an existing tree / KVER=<version> at the tree name.
       Known SHA256 (supported series: 6.12.x, 6.18.x, 7.3.x):
         6.18.71   d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536
         6.12.122  3fea74c2b35232d805ab085dfae85cb606a99f42153ea42a2794fb29c60f8a4f
         7.3.11    8113b22d40f3b971283e134e5c666b3ad7f3874d9c1e9bbc0356ca3ff6cfc65e
EOT
	exit 1
fi
TREE=$(cd "$TREE" && pwd)

KVER_DETECTED=$(sed -n 's/^VERSION = //p' "$TREE/Makefile" | head -1).$(sed -n 's/^PATCHLEVEL = //p' "$TREE/Makefile" | head -1).$(sed -n 's/^SUBLEVEL = //p' "$TREE/Makefile" | head -1)
if [ -z "${KVER_DETECTED//./}" ] || [ "$KVER_DETECTED" = ".." ]; then
	echo "ERROR: cannot detect kernel version from $TREE/Makefile" >&2
	exit 1
fi
if [ -n "${KVER:-}" ] && [ "$KVER" != "$KVER_DETECTED" ]; then
	echo "ERROR: KVER=$KVER does not match tree version $KVER_DETECTED ($TREE)" >&2
	exit 1
fi
KVER=$KVER_DETECTED

STAMP="$TREE/.ozhtty-"
step() { echo; echo "==== ozhtty build: $* ===="; }
need() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 || { echo "ERROR: missing '$c'" >&2; exit 1; }; done; }

patch_tree() {
	step "apply ozhtty patch set"
	need patch
	if [ -f "$TREE/kernel/printk/ozhtty-i18n-table.inc" ]; then
		echo "tree already patched: $TREE"; return
	fi
	"$ROOT/source/scripts/apply-kernel-patches.sh" "$TREE"
}

table() {
	step "translation table + unit tests"
	need python3 cc
	make -C "$ROOT/source/i18n/src" table test
}

config() {
	[ -f "${STAMP}config" ] && return
	step "kernel config"
	patch_tree; table
	need bc
	( cd "$TREE" && make x86_64_defconfig >/dev/null )
	# merge_config normalises the symbol to upper case, so the 16x16 font
	# choice is written directly afterwards.
	( cd "$TREE" && scripts/kconfig/merge_config.sh -m .config \
		"$ROOT/source/kernel/configs/ozhtty.config" >/dev/null )
	sed -i 's/^# CONFIG_FONT_CJK_16X16 is not set$/CONFIG_FONT_CJK_16x16=y/' "$TREE/.config"
	( cd "$TREE" && make olddefconfig >/dev/null )
	grep -q '^CONFIG_OZHTTY_KIF_BUILTIN=y$' "$TREE/.config" \
		|| { echo "ERROR: CONFIG_OZHTTY_KIF_BUILTIN not enabled" >&2; exit 1; }
	grep -q '^CONFIG_FONT_CJK_16x16=y$' "$TREE/.config" \
		|| { echo "ERROR: CONFIG_FONT_CJK_16x16 not enabled" >&2; exit 1; }
	touch "${STAMP}config"
}

kernel() {
	step "compile kernel ($JOBS jobs)"
	config
	need flex bison bc
	( cd "$TREE" && make -j"$JOBS" )
}

lkm() {
	step "compile ozhtty_i18n.ko"
	kernel
	make -C "$ROOT/source/i18n/src" KDIR="$TREE"
}

iso() {
	step "test ISO"
	lkm
	need busybox grub-mkimage grub-mkstandalone genisoimage mformat mcopy cpio gzip
	"$ROOT/source/scripts/build-test-iso.sh" "$TREE" "$OUT/ozhtty-$KVER-ttytest.iso"
	echo "boot it in qemu:  source/scripts/qemu-iso-test.sh bios [uefi]"
}

deb() {
	step "deb packages"
	lkm
	need dpkg-gencontrol dpkg-deb
	( cd "$TREE" && make -j"$JOBS" debian LOCALVERSION=-ozhtty )
	"$ROOT/source/scripts/package-deb.sh" "$TREE"
}

case "$TARGET" in
	patch)  patch_tree ;;
	config) config ;;
	kernel) kernel ;;
	lkm)    lkm ;;
	iso)    iso ;;
	deb)    deb ;;
	test)   table ;;
	all)    iso ;;
	*) sed -n '2,35p' "$0"; exit 1 ;;
esac

step "done ($TARGET)"
case "$TARGET" in
	iso|all) ls -la "$OUT/ozhtty-$KVER-ttytest.iso" ;;
	deb)     ls -la "$OUT"/*.deb ;;
esac
