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
	char *line = buf;
	size_t line_len = len;
	char *end;
	size_t i;

	/*
	 * Skip the "[  timestamp] " prefix emitted by record_print_text();
	 * never touch the text before it (it stays in place).
	 */
	if (line_len > 0 && line[0] == '[') {
		end = memchr(line, ']', line_len);
		if (end) {
			size_t skip = (size_t)(end - line) + 1;

			while (skip < line_len && line[skip] == ' ')
				skip++;
			line += skip;
			line_len -= skip;
		}
	}

	for (i = 0; i < OZHTTY_TABLE_SIZE; i++) {
		const char *en = ozhtty_table[i].en;
		const char *zh = ozhtty_table[i].zh;
		size_t en_len = strlen(en);
		size_t zh_len = strlen(zh);
		size_t head = (size_t)(line - buf);

		if (line_len < en_len || memcmp(line, en, en_len) != 0)
			continue;

		/* Keep room for the trailing NUL at buf[cap - 1]. */
		if (head + zh_len + (line_len - en_len) >= cap)
			continue;

		/* Tail after the matched English text. */
		memmove(line + zh_len, line + en_len, line_len - en_len);
		memcpy(line, zh, zh_len);
		buf[head + zh_len + (line_len - en_len)] = '\0';
		return head + zh_len + (line_len - en_len);
	}

	return len;
}

static const struct ozhtty_kif_ops ozhtty_ops = {
	.translate = ozhtty_translate,
};

static int __init ozhtty_i18n_init(void)
{
	int ret = ozhtty_kif_register(&ozhtty_ops);

	if (ret)
		pr_err("ozhtty-i18n: register failed (%d)\n", ret);
	else
		pr_info("ozhtty-i18n: translation table registered (%zu entries)\n",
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
