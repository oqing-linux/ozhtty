# SPDX-License-Identifier: GPL-2.0
# Build out-of-tree against the anchored kernel tree:
#   make -C souce/kernel/tree/linux-6.18.71 M=$(pwd) modules
obj-m += ozhtty_i18n.o

KDIR ?= ../../kernel/tree/linux-6.18.71

.PHONY: all modules clean check
all: modules

modules:
	$(MAKE) -C $(KDIR) M=$(CURDIR) modules

clean:
	$(MAKE) -C $(KDIR) M=$(CURDIR) clean

# Placeholder validation gate (technical document 4.2.5) before shipping
# any translation table change.
check:
	python3 ../tools/check-placeholders.py ../po/*.po
