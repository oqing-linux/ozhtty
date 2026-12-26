#!/bin/bash
# ozhtty one-shot build: pristine linux-6.18.71 source tree -> patched tree
# -> kernel -> translation LKM -> bootable test ISO / .deb packages.
#
# Like the cjktty-patches repo, this project ships patches only. Download the
# kernel yourself (kernel.org linux-6.18.71.tar.xz, SHA256 below) and unpack
# it; nothing is downloaded for you.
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
# Everything lands under source/kernel/tree/ (git-ignored):
#   source/kernel/tree/linux-6.18.71/             patched, built kernel tree
#   source/kernel/tree/ozhtty-6.18.71-ttytest.iso  test ISO
#   source/kernel/tree/*.deb                      packages
#
# Optional environment:
#   JOBS=N        parallel jobs (default: nproc)
#   TREE=DIR      kernel tree location (default: source/kernel/tree/linux-6.18.71)
#   OUT=DIR       output directory   (default: source/kernel/tree)
set -eu

KVER=6.18.71
# Verify your download:  sha256sum linux-6.18.71.tar.xz
KSHA=d11c81147c62c5e79497a5b21c53e157cc76ffca768b677f52d8433664896536

ROOT=$(cd "$(dirname "$0")" && pwd)
TREE=${TREE:-$ROOT/source/kernel/tree/linux-$KVER}
OUT=${OUT:-$ROOT/source/kernel/tree}
JOBS=${JOBS:-$(nproc)}
TARGET=${1:-all}

STAMP="$TREE/.ozhtty-"
step() { echo; echo "==== ozhtty build: $* ===="; }
need() { for c in "$@"; do command -v "$c" >/dev/null 2>&1 || { echo "ERROR: missing '$c'" >&2; exit 1; }; done; }

patch_tree() {
	step "apply ozhtty patch set"
	need patch
	if [ ! -f "$TREE/Makefile" ] || [ "$(sed -n 's/^VERSION = //p' "$TREE/Makefile")" != 6 ] \
	   || [ "$(sed -n 's/^SUBLEVEL = //p' "$TREE/Makefile")" != 71 ]; then
		cat >&2 <<EOT
ERROR: no pristine linux-$KVER tree at $TREE
       Get the kernel yourself, e.g.:
         wget https://cdn.kernel.org/pub/linux/kernel/v6.x/linux-$KVER.tar.xz
         echo "$KSHA  linux-$KVER.tar.xz" | sha256sum -c
         tar xf linux-$KVER.tar.xz -C $OUT/
       or point TREE= at an existing tree.
EOT
		exit 1
	fi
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
	make -C "$ROOT/source/i18n/src"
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
	*) sed -n '2,21p' "$0"; exit 1 ;;
esac

step "done ($TARGET)"
case "$TARGET" in
	iso|all) ls -la "$OUT/ozhtty-$KVER-ttytest.iso" ;;
	deb)     ls -la "$OUT"/*.deb ;;
esac
