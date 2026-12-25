// SPDX-License-Identifier: GPL-2.0
/*
 * ozhtty-i18n: kernel console translation module (LKM)
 *
 * Registers a translation table with the ozhtty-kif hook.  The table is
 * keyed by the original English string; unmatched text falls through to
 * English.  Translation content updates never require a kernel rebuild
 * (technical document, section 3.2).
 *
 * NOTE (v0.1): the entries below are placeholders for the stage-1 MVP.
 * Real translations must pass the terminology review (document ch. 12)
 * and tools/check-placeholders.py before being committed.
 */
#include <linux/init.h>
#include <linux/module.h>
#include <linux/string.h>
#include <linux/types.h>

#include <linux/ozhtty-kif.h>

static const struct {
	const char *en;
	const char *zh;
} ozhtty_table[] = {
	/* TODO(terminology): stage-1 seed entries, pending review. */
	{ "Booting the kernel.\n",			"正在启动内核。\n" },
	{ "Run /sbin/init as init process\n",		"以 init 进程运行 /sbin/init\n" },
	{ "Freeing unused kernel image memory\n",	"释放未使用的内核镜像内存\n" },
	{ "Write protecting the kernel read-only data:\n",
							"对内核只读数据启动写保护：\n" },
	{ "Memory: ",					"内存：" },
	{ "Ready.\n",					"就绪。\n" },
};

#define OZHTTY_TABLE_SIZE	ARRAY_SIZE(ozhtty_table)

/*
 * Match against the message body: strip the standard printk prefix
 * ("[timestamp] level|") that record_print_text() produces, then look
 * for a table entry that starts the remaining line.  A prefix match is
 * enough for v0.1; exact-match refinement lands with the real table.
 */
static size_t ozhtty_translate(char *buf, size_t len, size_t cap)
{
	const char *p = buf;
	size_t i;

	/* Skip optional "[ts] " prefix; level flags already rendered. */
	while (len > 0 && (*p == '[' || (*p >= '0' && *p <= '9') ||
			   *p == '.' || *p == ' ')) {
		p++;
		len--;
	}

	for (i = 0; i < OZHTTY_TABLE_SIZE; i++) {
		const char *en = ozhtty_table[i].en;
		const char *zh = ozhtty_table[i].zh;
		size_t en_len = strlen(en);
		size_t zh_len = strlen(zh);

		if (len < en_len || memcmp(p, en, en_len) != 0)
			continue;

		/* Replacement must stay within the buffer capacity. */
		if ((p - buf) + zh_len + (len - en_len) > cap)
			continue;

		/* Tail after the matched English text. */
		memmove(p + zh_len, p + en_len, len - en_len);
		memcpy(p, zh, zh_len);
		return (p - buf) + zh_len + (len - en_len);
	}

	return len;
}

static const struct ozhtty_kif_ops ozhtty_ops = {
	.translate = ozhtty_translate,
};

static int __init ozhtty_i18n_init(void)
{
	int ret = ozhtty_kif_register(&ozhtty_ops);

	pr_info("ozhtty-i18n: translation table registered (%u entries)\n",
		OZHTTY_TABLE_SIZE);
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
