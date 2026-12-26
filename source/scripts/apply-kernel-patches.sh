#!/bin/sh
# Apply the ozhtty kernel patch set to a pristine linux-6.18.71 tree.
#
# Usage: source/scripts/apply-kernel-patches.sh <kernel-tree-dir>
#
# Order is significant:
#   1. 16x16 font data   -> creates font_cjk_16x16.h / (empty) font_cjk_32x32.h
#   2. cjktty code       -> creates font_cjk_{16,32}x32.c, VT/fbcon changes
#   3. 32x32 font data   -> fills font_cjk_32x32.h, updates .pref
#   4. bidi comment fix  -> strips raw bidi chars from font header comments
#                           (GCC >= 15 -Wbidi-chars + CONFIG_WERROR=y)
#   5. KIF hook          -> printk/nbcon hooks, ozhtty-kif.[ch], vt export
#   6. KIF config        -> CONFIG_OZHTTY_KIF, ozhtty.lang= doc, MAINTAINERS
#   7. KIF built-in      -> CONFIG_OZHTTY_KIF_BUILTIN, ozhtty-kif-builtin.c
#   8. console-printk-utf8 -> vt_console_print UTF-8 decode + CJKTTY wide cells
#
# The generated translation table (i18n/src/ozhtty_i18n_table.inc) is copied
# into kernel/printk/ozhtty-i18n-table.inc for the built-in table build.
set -eu

TREE=${1:?usage: $0 <kernel-tree-dir>}
HERE=$(cd "$(dirname "$0")/.." && pwd)
P="$HERE/kernel/patches"

cd "$TREE"
for p in \
	"$P/cjktty/6.18/cjktty-font-unifont-18.0.01.patch" \
	"$P/cjktty/6.18/cjktty-code-6.18.63.patch" \
	"$P/cjktty/6.18/cjktty-add-cjk32x32-font-data.patch" \
	"$P/cjktty/6.18/ozhtty-cjktty-font-header-bidi-fix.patch" \
	"$P/kif/6.18/0002-kif-hook.patch" \
	"$P/kif/6.18/0003-kif-config.patch" \
	"$P/kif/6.18/0004-kif-builtin.patch" \
	"$P/cjktty/6.18/ozhtty-console-printk-utf8.patch"; do
	echo "=== $(basename "$p")"
	patch -p1 --batch --forward --fuzz=0 < "$p"
done

cp "$HERE/i18n/src/ozhtty_i18n_table.inc" "$TREE/kernel/printk/ozhtty-i18n-table.inc"
echo "ozhtty kernel patch set applied to $TREE (table inc copied)"
