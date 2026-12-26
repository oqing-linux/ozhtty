/* SPDX-License-Identifier: GPL-2.0 */
/*
 * ozhtty-kif: kernel translation hook (KIF) public interface
 *
 * The kernel patch exposes only a tiny, version-stable hook surface.
 * All translation logic (hash table, fallback, placeholder handling)
 * lives in the loadable module (ozhtty_i18n), which registers itself
 * through ozhtty_kif_register().  The printk ring buffer always keeps
 * the original English text; translation happens only when a record is
 * about to be rendered on a physical vt/fbcon console.
 */
#ifndef _LINUX_OZHTTY_KIF_H
#define _LINUX_OZHTTY_KIF_H

#include <linux/types.h>

struct console;
struct tty_driver;

/* Exported by drivers/tty/vt/vt.c: identifies the physical vt/fbcon console. */
extern struct tty_driver *vt_console_device(struct console *c, int *index);

/*
 * Translation callback supplied by the ozhtty_i18n module.
 *
 * @buf   formatted record text, may be modified in place
 * @len   current text length
 * @cap   buffer capacity (must not be exceeded; UTF-8 boundary aware)
 *
 * Returns the new text length.  Unmatched text must be left untouched
 * (English fallback, per design).
 */
struct ozhtty_kif_ops {
	size_t (*translate)(char *buf, size_t len, size_t cap);
};

#ifdef CONFIG_OZHTTY_KIF

int ozhtty_kif_register(const struct ozhtty_kif_ops *ops);
void ozhtty_kif_unregister(const struct ozhtty_kif_ops *ops);

/* Called by printk core before handing a record to the console backend. */
void ozhtty_kif_console_translate(char *buf, size_t cap, size_t *len,
				  const struct console *con);

#else /* !CONFIG_OZHTTY_KIF */

static inline int ozhtty_kif_register(const struct ozhtty_kif_ops *ops)
{
	return -ENODEV;
}

static inline void ozhtty_kif_unregister(const struct ozhtty_kif_ops *ops)
{
}

static inline void ozhtty_kif_console_translate(char *buf, size_t cap,
						size_t *len,
						const struct console *con)
{
}

#endif /* CONFIG_OZHTTY_KIF */

#endif /* _LINUX_OZHTTY_KIF_H */
