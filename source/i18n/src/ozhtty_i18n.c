// SPDX-License-Identifier: GPL-2.0
/*
 * ozhtty-i18n: kernel console translation module (LKM)
 *
 * Registers the generated translation table with the ozhtty-kif hook.
 * The table is keyed by the original English format template (msgid);
 * the runtime matcher captures the formatted placeholder values from the
 * printk record and rebuilds the line from the Chinese template (msgstr).
 * Unmatched text falls through to English (technical document 4.2.1).
 *
 * Translation content updates only require rebuilding this module and the
 * generated table need not touch the kernel (document 3.2).  The same
 * generated table is compiled into the kernel as the built-in table when
 * CONFIG_OZHTTY_KIF_BUILTIN is enabled; this module then overrides it.
 *
 * Table source: source/i18n/po/ozhtty-zh_CN.po
 * Regenerate:   make -C source/i18n/src table
 */
#include <linux/init.h>
#include <linux/module.h>
#include <linux/string.h>
#include <linux/types.h>

#include <linux/ozhtty-kif.h>

#include "ozhtty_i18n_table.inc"

static const struct ozhtty_kif_ops ozhtty_ops = {
	.translate = ozhtty_translate,
};

static int __init ozhtty_i18n_init(void)
{
	int ret = ozhtty_kif_register(&ozhtty_ops);

	if (ret)
		pr_err("ozhtty-i18n: register failed (%d)\n", ret);
	else
		pr_info("ozhtty-i18n: translation table registered (%u+%u entries)\n",
			(unsigned int)OZHTTY_TPL_COUNT,
			(unsigned int)OZHTTY_TPL_ANY_COUNT);
	return ret;
}
module_init(ozhtty_i18n_init);

static void __exit ozhtty_i18n_exit(void)
{
	ozhtty_kif_unregister(&ozhtty_ops);
	pr_info("ozhtty-i18n: translation table unregistered\n");
}
module_exit(ozhtty_i18n_exit);

MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("ozhtty console translation table (ozhtty-i18n)");
MODULE_AUTHOR("oqing-linux");
