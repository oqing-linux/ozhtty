#!/bin/sh
# Apply the ozhtty kernel patch set to a pristine kernel tree.
#
# The patch series is selected from the target tree's Makefile
# VERSION.PATCHLEVEL, using ozhtty/series/<major.minor> at the repository
# root (the same directory as the technical document).
# Version-independent payloads (CJK font data, KIF C sources, generated
# translation table) are shared under ozhtty/*/common or source/i18n/ and
# are copied into the tree by this script.
#
# Usage: source/scripts/apply-kernel-patches.sh <kernel-tree-dir>
set -eu

TREE=$(cd "${1:?usage: $0 <kernel-tree-dir>}" 2>/dev/null && pwd) || {
	echo "ERROR: no such directory: $1" >&2
	exit 1
}
HERE=$(cd "$(dirname "$0")/.." && pwd)
ROOT=$(cd "$HERE/.." && pwd)
P="$ROOT/ozhtty"

if [ ! -f "$TREE/Makefile" ]; then
	echo "ERROR: $TREE is not a kernel tree (no Makefile)" >&2
	exit 1
fi

KVER_MAJOR=$(sed -n 's/^VERSION = //p' "$TREE/Makefile" | head -1)
KVER_MINOR=$(sed -n 's/^PATCHLEVEL = //p' "$TREE/Makefile" | head -1)
KDIR_VER="$KVER_MAJOR.$KVER_MINOR"
SERIES="$P/series/$KDIR_VER"

if [ ! -f "$SERIES" ]; then
	echo "ERROR: no ozhtty patch series for Linux $KDIR_VER" >&2
	echo "       supported: $(ls "$P/series" 2>/dev/null | tr '\n' ' ')" >&2
	exit 1
fi

cd "$TREE"
while IFS= read -r rel || [ -n "$rel" ]; do
	case "$rel" in ''|\#*) continue ;; esac
	p="$P/$rel"
	if [ ! -f "$p" ]; then
		echo "ERROR: missing patch $p" >&2
		exit 1
	fi
	echo "=== $rel"
	patch -p1 --batch --forward --fuzz=0 < "$p"
done < "$SERIES"

# KIF C sources are shared across kernel versions (patches only add the
# hook points and build/Kconfig plumbing).
cp "$P/kif/common/ozhtty-kif.h" "$TREE/include/linux/ozhtty-kif.h"
cp "$P/kif/common/ozhtty-kif.c" "$TREE/kernel/printk/ozhtty-kif.c"
cp "$P/kif/common/ozhtty-kif-builtin.c" "$TREE/kernel/printk/ozhtty-kif-builtin.c"

# The generated translation table is copied into the built-in table build.
cp "$HERE/i18n/src/ozhtty_i18n_table.inc" "$TREE/kernel/printk/ozhtty-i18n-table.inc"
echo "ozhtty kernel patch set ($KDIR_VER) applied to $TREE (KIF sources + table inc copied)"
