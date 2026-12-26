# SPDX-License-Identifier: GPL-2.0
# Build out-of-tree against a patched kernel tree:
#   make KDIR=/path/to/linux-tree M=$(pwd) modules
# build.sh passes KDIR=<the tree it built>. Without KDIR, prefer 6.18.71 if
# present, otherwise pick the highest-version linux-* tree under kernel/tree/.
obj-m += ozhtty_i18n.o

KDIR ?= $(if $(wildcard ../../kernel/tree/linux-6.18.71),../../kernel/tree/linux-6.18.71,$(lastword $(sort $(wildcard ../../kernel/tree/linux-*))))

.PHONY: all modules clean check table test
all: modules

modules:
	$(MAKE) -C $(KDIR) M=$(CURDIR) modules

clean:
	$(MAKE) -C $(KDIR) M=$(CURDIR) clean

# Validate the PO catalogue (technical document 4.2.5) and regenerate
# the C table include from it.
table:
	python3 ../tools/check-placeholders.py ../po/ozhtty-zh_CN.po
	python3 ../tools/gen-table.py ../po/ozhtty-zh_CN.po ozhtty_i18n_table.inc

# Userspace unit test for the generated matcher.
test:
	$(CC) -Wall -Wextra -I. -o /tmp/ozhtty_test_table ../tools/test_table.c
	/tmp/ozhtty_test_table
