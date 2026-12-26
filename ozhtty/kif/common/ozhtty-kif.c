// SPDX-License-Identifier: GPL-2.0
/*
 * ozhtty-kif: kernel translation hook (core side)
 *
 * Design (see ozhtty technical document, section 4.2):
 *   - printk ring buffer always stores the original English text;
 *     translation applies only at the last hop before a physical
 *     vt/fbcon console renders a record.
 *   - Serial consoles, netconsole, extended (kmsg/msgid) consoles and
 *     panic/oops output are never translated.  The panic guard lives at
 *     the call sites in printk.c / nbcon.c, where the context is known;
 *     oops_in_progress, interrupt context and a kernel built without a
 *     CJK font are rejected here (doc 5.1/5.2 forced-English rules).
 *   - The nbcon atomic path is skipped at the call sites; legacy console
 *     output in process context is translated, keeping early-boot logs
 *     Chinese while interrupt-context logs stay in English.
 *   - All heavy logic (hash table, UTF-8 validation, fallback) lives in
 *     the loadable module; this file only owns the registration state,
 *     the language switch and the stable hook ABI.
 *
 * Boot parameter: ozhtty.lang=zh_CN   (any "zh*" activates translation)
 * Runtime switch:  /proc/sys/kernel/ozhtty_lang   (0 = off, 1 = on)
 */
#include <linux/console.h>
#include <linux/export.h>
#include <linux/init.h>
#include <linux/preempt.h>
#include <linux/printk.h>
#include <linux/rcupdate.h>
#include <linux/string.h>
#include <linux/sysctl.h>

#include <linux/ozhtty-kif.h>

/*
 * Terminal capability detection (doc 5.1): a kernel built without any
 * CJK-capable vt font cannot render Chinese glyphs, so translation is
 * disabled globally rather than emitting unrenderable UTF-8.
 */
#if defined(CONFIG_FONT_CJK_16x16) || defined(CONFIG_FONT_CJK_32x32)
#define OZHTTY_KIF_HAS_CJK_FONT	1
#else
#define OZHTTY_KIF_HAS_CJK_FONT	0
#endif

static bool ozhtty_kif_lang_active;

#ifdef CONFIG_OZHTTY_KIF_BUILTIN
/* Defined in kernel/printk/ozhtty-kif-builtin.c (generated table). */
extern const struct ozhtty_kif_ops ozhtty_builtin_ops;
#define OZHTTY_KIF_DEFAULT_OPS	(&ozhtty_builtin_ops)
#else
#define OZHTTY_KIF_DEFAULT_OPS	NULL
#endif

static const struct ozhtty_kif_ops __rcu *ozhtty_kif_ops = OZHTTY_KIF_DEFAULT_OPS;

int ozhtty_kif_register(const struct ozhtty_kif_ops *ops)
{
	if (!ops || !ops->translate)
		return -EINVAL;

	rcu_assign_pointer(ozhtty_kif_ops, ops);
	return 0;
}
EXPORT_SYMBOL_GPL(ozhtty_kif_register);

void ozhtty_kif_unregister(const struct ozhtty_kif_ops *ops)
{
	/* Only clear the slot if it still holds this registration. */
	if (rcu_access_pointer(ozhtty_kif_ops) != ops)
		return;
	/* Fall back to the built-in table (if any). */
	rcu_assign_pointer(ozhtty_kif_ops, OZHTTY_KIF_DEFAULT_OPS);
	synchronize_rcu();
}
EXPORT_SYMBOL_GPL(ozhtty_kif_unregister);

static bool ozhtty_console_is_vt(const struct console *con)
{
	return con->device == vt_console_device;
}

void ozhtty_kif_console_translate(char *buf, size_t cap, size_t *len,
				  const struct console *con)
{
	const struct ozhtty_kif_ops *ops;

	if (!ozhtty_kif_lang_active || *len == 0)
		return;

	/* Forced English: fatal dumps, interrupt context, no CJK font. */
	if (!OZHTTY_KIF_HAS_CJK_FONT || oops_in_progress || in_interrupt())
		return;

	if (!ozhtty_console_is_vt(con))
		return;

	/*
	 * Read-side critical section: ozhtty_kif_unregister() publishes the
	 * fallback and then waits for a grace period, which only protects a
	 * reader that is inside rcu_read_lock().  Without it the module could
	 * be unloaded while a console thread is still executing translate().
	 * translate() only does table lookups and memcpy, so it is safe here.
	 */
	rcu_read_lock();
	ops = rcu_dereference(ozhtty_kif_ops);
	if (ops && ops->translate)
		*len = ops->translate(buf, *len, cap);
	rcu_read_unlock();
}

static int __init ozhtty_kif_lang_setup(char *s)
{
	/* Any "zh*" language code activates Chinese output. */
	ozhtty_kif_lang_active = !strncmp(s, "zh", 2);
	return 0;
}
__setup("ozhtty.lang=", ozhtty_kif_lang_setup);

static struct ctl_table ozhtty_kif_sysctl[] = {
	{
		.procname	= "ozhtty_lang",
		.data		= &ozhtty_kif_lang_active,
		.maxlen		= sizeof(bool),
		.mode		= 0644,
		.proc_handler	= proc_dobool,
	},
};

static int __init ozhtty_kif_init(void)
{
	register_sysctl_init("kernel", ozhtty_kif_sysctl);
	return 0;
}
core_initcall(ozhtty_kif_init);
