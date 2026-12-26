// SPDX-License-Identifier: GPL-2.0
/*
 * Userspace unit test for the generated ozhtty matcher (ozhtty_i18n_table.inc).
 *
 * Build & run:  make -C source/i18n/src test
 */
#include <stdbool.h>
#include <stddef.h>
#include <stdio.h>
#include <string.h>

#include "ozhtty_i18n_table.inc"

static int fails;
static int total;

static void chk(const char *name, const char *in, const char *want)
{
	char buf[1024];
	size_t len = strlen(in);
	size_t out;

	memcpy(buf, in, len + 1);
	out = ozhtty_translate(buf, len, sizeof(buf));
	total++;
	if (strcmp(buf, want) != 0 || out != strlen(want)) {
		printf("FAIL %s\n  got : [%s] (len %zu)\n  want: [%s]\n",
		       name, buf, out, want);
		fails++;
	} else {
		printf("ok   %s\n", name);
	}
}

static void chk_cap(const char *name, const char *in, size_t cap)
{
	char buf[1024];
	size_t len = strlen(in);
	size_t out;

	memcpy(buf, in, len + 1);
	out = ozhtty_translate(buf, len, cap);
	total++;
	/* Output must never exceed cap-1 and must stay NUL-terminated. */
	if (out != len || strcmp(buf, in) != 0) {
		printf("FAIL %s (cap %zu): expected unchanged fallback\n", name, cap);
		fails++;
	} else {
		printf("ok   %s\n", name);
	}
}

int main(void)
{
	/* --- plain literal lines --- */
	chk("bios-map",
	    "BIOS-provided physical RAM map:\n",
	    "BIOS 提供的物理内存映射: \n");
	chk("command-line", "Command line: console=ttyS0 panic=-1\n",
	    "命令行: console=ttyS0 panic=-1\n");
	chk("nx-active",
	    "NX (Execute Disable) protection: active\n",
	    "NX（执行禁用）保护: 已启用\n");
	chk("scsi-init", "SCSI subsystem initialized\n", "SCSI 子系统已初始化\n");

	/* --- timestamp prefix is preserved --- */
	chk("timestamp-prefix",
	    "[    0.000000] SCSI subsystem initialized\n",
	    "[    0.000000] SCSI 子系统已初始化\n");

	/* --- numeric capture with length modifiers --- */
	chk("memory-9-args",
	    "Memory: 974036K/1048056K available (19257K kernel code, 2909K rwdata, 17780K rodata, 2840K init, 840K bss, 70252K reserved, 0K cma-reserved)\n",
	    "内存: 974036K/1048056K 可用（内核代码 19257K，读写数据 2909K，只读数据 17780K，init 2840K，bss 840K，保留 70252K，CMA 保留 0K）\n");
	chk("pid_max",
	    "pid_max: default: 32768 minimum: 301\n",
	    "pid_max: 默认: 32768 最小值: 301\n");
	chk("mtrr",
	    "MTRR map: 4 entries (3 fixed + 1 variable; max 19), built from 8 variable MTRRs\n",
	    "MTRR 映射: 4 个条目（3 固定 + 1 可变；最大 19），由 8 个可变 MTRR 构建\n");
	chk("usb-driver",
	    "usbcore: registered new interface driver usbfs\n",
	    "usbcore: 已注册新的接口驱动 usbfs\n");

	/* --- %s capture and string anchoring --- */
	chk("hugepage",
	    "HugeTLB: registered 2.00 MiB page size, pre-allocated 0 pages\n",
	    "HugeTLB: 已注册 2.00 MiB 页大小，预分配 0 页\n");
	chk("cpuidle",
	    "cpuidle: using governor menu\n",
	    "cpuidle: 使用调节器 menu\n");
	chk("switched-clocksource",
	    "clocksource: Switched to clocksource tsc-early\n",
	    "clocksource: 已切换到时钟源 tsc-early\n");

	/* --- numbered reordering --- */
	chk("hugeltb-reorder",
	    "HugeTLB: 28 KiB vmemmap can be freed for a 2.00 MiB page\n",
	    "HugeTLB: 可为一个 2.00 MiB 页释放 28 KiB vmemmap\n");
	chk("acpi-gpe-reorder",
	    "ACPI: Enabled 2 GPEs in block 00 to 0F\n",
	    "ACPI: 在块 00 到 0F 中启用了 2 个 GPE\n");
	chk("futex-reorder",
	    "futex hash table entries: 512 (32768 bytes on 1 NUMA nodes, total 32 KiB, linear).\n",
	    "futex 哈希表条目: 512（32768 字节，共 1 个 NUMA 节点，合计 32 KiB，linear）。\n");

	/* --- messages that themselves start with padding spaces --- */
	chk("leading-space-plain",
	    "  No soundcards found.\n",
	    "  未找到声卡。\n");
	chk("leading-space-timestamp",
	    "[    0.000000]   No soundcards found.\n",
	    "[    0.000000]   未找到声卡。\n");
	chk("leading-space-node",
	    "  node   0: [mem 0x0000000000000000-0x000000000009efff]\n",
	    "  节点   0: [mem 0x0000000000000000-0x000000000009efff]\n");

	/* --- generic leading-placeholder template --- */
	chk("hash-table-generic",
	    "Dentry cache hash table entries: 131072 (order: 8, 1048576 bytes, linear)\n",
	    "Dentry cache 哈希表条目: 131072（order: 8，1048576 字节，linear）\n");

	/* --- adjacent multi-%s and numeric/hex specifiers --- */
	chk("i8042-ps2",
	    "i8042: PNP: PS/2 Controller [PNP0303:KBD,PNP0f13:MOU] at 0x60,0x64 irq 1,12\n",
	    "i8042: PNP: PS/2 控制器 [PNP0303:KBD,PNP0f13:MOU] 位于 0x60,0x64 irq 1,12\n");
	chk("printk-console",
	    "printk: legacy console [ttyS0] enabled\n",
	    "printk: legacy 控制台 [ttyS0] 已启用\n");

	/* --- fallback: untouched English --- */
	chk("no-match",
	    "Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)\n",
	    "Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)\n");
	chk("partial-no-match",
	    "Random text 123\n", "Random text 123\n");
	chk("mid-line-differs",
	    "Command line: foo\n extra", "Command line: foo\n extra");

	/* --- batch 3: A-level error messages --- */
	chk("nvme-io-timeout",
	    "nvme nvme0: I/O tag 12 (0014) QID 3 timeout, disable controller\n",
	    "nvme nvme0: I/O tag 12 (0014) QID 3 超时，禁用控制器\n");
	chk("ext4-error",
	    "EXT4-fs error (device sda1): ext4_journal_check_start:83: comm kworker/u16:3: e2fsck requested\n",
	    "EXT4-fs 错误 (设备 sda1): ext4_journal_check_start:83: comm kworker/u16:3: e2fsck requested\n");
	chk("i2c-hid-reset",
	    "i2c_hid_acpi i2c-ELAN1203:00: failed to reset device: -110\n",
	    "i2c_hid_acpi i2c-ELAN1203:00: 复位设备失败: -110\n");
	chk("usb-enumerate-fail",
	    "usb 3-2: unable to enumerate USB device\n",
	    "usb 3-2: 无法枚举 USB 设备\n");
	chk("xfs-shutdown",
	    "XFS (sdb2): Filesystem has been shut down due to log error (0x5).\n",
	    "XFS (sdb2): 文件系统因日志错误已关闭 (0x5)。\n");

	/* --- batch 4: block/i915/SCSI/md --- */
	chk("blk-io-error",
	    "I/O error, dev sda, sector 2048 op 0x1:(READ) flags 0x80700 phys_seg 1 prio class 0\n",
	    "I/O 错误，dev sda，扇区 2048，op 0x1:(READ)，flags 0x80700，phys_seg 1，prio class 0\n");
	chk("sd-unit-not-ready",
	    "sd 2:0:0:0: [sda] Unit Not Ready\n",
	    "sd 2:0:0:0: [sda] 单元未就绪\n");
	chk("i915-gt-reset",
	    "[drm:intel_gt_reset] *ERROR* GT0: Failed to reset chip\n",
	    "[drm:intel_gt_reset] *ERROR* GT0: 芯片重置失败\n");
	chk("md-raid1-two-line",
	    "[ 2.736013] md/raid1:md126: Disk failure on sdb, disabling device.\n[ 2.736013] md/raid1:md126: Operation continuing on 1 devices.\n",
	    "[ 2.736013] md/raid1:md126: 磁盘 sdb 发生故障，禁用该设备。\n[ 2.736013] md/raid1:md126: 继续在 1 个设备上运行。\n");

	/* --- capacity guard: must fall back instead of overflowing --- */
	chk_cap("cap-tiny", "Command line: x\n", 8);
	chk_cap("cap-exact-fit", "SCSI subsystem initialized\n", 4);

	/* --- UTF-8 validity guard used for translation output --- */
	{
		static const char ok1[] = "ASCII";
		static const char ok2[] = "中文";
		static const char bad_lone[] = { (char)0x80, 0 };
		static const char bad_trunc[] = { (char)0xe4, (char)0xb8, 0 };
		static const char bad_overlong[] = { (char)0xc0, (char)0x80, 0 };
		static const char bad_surrogate[] = { (char)0xed, (char)0xa0, (char)0x80, 0 };
		static const char bad_large[] = { (char)0xf5, (char)0x80, (char)0x80, (char)0x80, 0 };
		static const struct {
			const char *name;
			const char *s;
			size_t len;
			bool want;
		} u[] = {
			{ "utf8-ascii", ok1, sizeof(ok1) - 1, true },
			{ "utf8-cjk", ok2, sizeof(ok2) - 1, true },
			{ "utf8-lone-cont", bad_lone, 1, false },
			{ "utf8-truncated", bad_trunc, 2, false },
			{ "utf8-overlong", bad_overlong, 2, false },
			{ "utf8-surrogate", bad_surrogate, 3, false },
			{ "utf8-out-of-range", bad_large, 4, false },
		};
		size_t k;

		for (k = 0; k < sizeof(u) / sizeof(u[0]); k++) {
			total++;
			if (ozhtty_utf8_valid(u[k].s, u[k].len) != u[k].want) {
				printf("FAIL %s\n", u[k].name);
				fails++;
			} else {
				printf("ok   %s\n", u[k].name);
			}
		}
	}

	printf("\n%d/%d checks passed\n", total - fails, total);
	return fails ? 1 : 0;
}
