// SPDX-License-Identifier: GPL-2.0
/*
 * ozhtty-kif: built-in core translation table (compile-in mode)
 *
 * Includes the generated table (ozhtty-i18n-table.inc, copied into
 * kernel/printk/ by source/scripts/apply-kernel-patches.sh) so that boot
 * messages can be translated before any module has been loaded
 * (technical document 4.2.2).  The ozhtty-i18n module may still register
 * later to override this table at runtime.
 */
#include <linux/string.h>
#include <linux/types.h>

#include <linux/ozhtty-kif.h>

#include "ozhtty-i18n-table.inc"

const struct ozhtty_kif_ops ozhtty_builtin_ops = {
	.translate = ozhtty_translate,
};
