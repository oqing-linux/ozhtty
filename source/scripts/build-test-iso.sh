#!/bin/bash
# Build a Ventoy-bootable hybrid ISO for ozhtty physical-machine TTY testing.
#
# Contents: ozhtty kernel + busybox-static initramfs providing a shell TTY.
# Boot paths:
#   BIOS : GRUB core (cdboot.img + core.img, iso9660 fs) -> kernel/initrd on ISO
#   UEFI : grub-mkstandalone x86_64-efi with kernel+initrd+cfg fully embedded
#          (self-contained bootx64.efi inside an El Torito EFI FAT image)
# Post-process: isohybrid --uefi so raw dd / Ventoy also work.
#
# Usage: build-test-iso.sh <kernel-tree-dir> <output.iso>
#   <kernel-tree-dir> : fully built tree (arch/x86/boot/bzImage ready)
set -eu

TREE=${1:?usage: $0 <kernel-tree-dir> <output.iso>}
OUT=${2:?usage: $0 <kernel-tree-dir> <output.iso>}

BZIMAGE=$TREE/arch/x86/boot/bzImage
[ -f "$BZIMAGE" ] || { echo "ERROR: $BZIMAGE not found (build the kernel first)" >&2; exit 1; }
[ -x /bin/busybox ] && file /bin/busybox | grep -q 'statically linked' \
  || { echo "ERROR: /bin/busybox must be statically linked (apt install busybox-static)" >&2; exit 1; }
[ -f /usr/lib/grub/i386-pc/cdboot.img ] || { echo "ERROR: grub-pc-bin missing" >&2; exit 1; }
[ -d /usr/lib/grub/x86_64-efi ] || { echo "ERROR: grub-efi-amd64-bin missing" >&2; exit 1; }

WORK=$TREE/../ozhtty-testiso-staging
rm -rf "$WORK"
mkdir -p "$WORK/initramfs/bin" "$WORK/iso/boot/grub"

KVER=$(cat "$TREE/include/config/kernel.release")

# ---------- initramfs: busybox shell TTY test environment ----------
INITRD=$WORK/iso/boot/initramfs-ozhtty.img
cp /bin/busybox "$WORK/initramfs/bin/busybox"
chmod 755 "$WORK/initramfs/bin/busybox"
# kernel execve of /init needs /bin/sh for the shebang before busybox --install runs
ln -sf busybox "$WORK/initramfs/bin/sh"

cat > "$WORK/initramfs/init" <<EOF
#!/bin/sh
/bin/busybox --install -s /bin
# PID 1 is this shell (no real init), so plain reboot/poweroff would only
# signal init and do nothing; wrap them to force the direct syscalls.
for a in reboot poweroff halt; do
	rm -f /bin/\$a
	printf '#!/bin/sh\nexec /bin/busybox %s -f "\$@"\n' "\$a" > /bin/\$a
	chmod 755 /bin/\$a
done
# busybox ash (standalone build) resolves applet names before PATH, so a bare
# "reboot" would run the built-in applet (non-forced, a no-op here) and skip
# the /bin wrappers. Shell functions outrank applets, so define them for
# interactive shells (ENV is read by non-login interactive ash).
mkdir -p /etc
cat > /etc/ozhtty.sh <<'InnerEOF'
reboot()   { /bin/busybox reboot -f "$@"; }
poweroff() { /bin/busybox poweroff -f "$@"; }
halt()     { /bin/busybox halt -f "$@"; }
InnerEOF
export ENV=/etc/ozhtty.sh
echo '. /etc/ozhtty.sh' >> /etc/profile
mkdir -p /proc /sys /dev/pts /tmp
mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev 2>/dev/null
mount -t devpts none /dev/pts 2>/dev/null
hostname ozhtty-test
echo
echo "=========================================================="
echo "  ozhtty $KVER 实体机 TTY 测试环境（busybox）"
echo "  屏幕应显示中文内核日志；串口(ttyS0)保持英文"
echo "  注: 随后的 失败/错误/超时 告警均为演示注入，并非真实故障"
echo "----------------------------------------------------------"
echo "  常用命令："
echo "    dmesg | tail -40                     查看内核日志"
echo "    dmesg -c                             清空日志回显"
echo "    cat /proc/sys/kernel/ozhtty_lang     语言开关(1=中文)"
echo "    echo 0 > /proc/sys/kernel/ozhtty_lang 切英文"
echo "    echo 1 > /proc/sys/kernel/ozhtty_lang 切中文"
echo "    insmod /ozhtty_i18n.ko               LKM 接管翻译"
echo "    rmmod ozhtty_i18n                    回退内置表"
echo "    zh [条数]                            随机注入一批内核消息（内核翻译成中文）"
echo "    uname -a                             内核版本"
echo "    cat /proc/cmdline                    启动参数"
echo "    lsmod                                已加载模块"
echo "    reboot | poweroff | halt             重启 / 关机 / 挂起"
echo "=========================================================="
echo
# Translation-verification: load the LKM (fresh table) and inject sample
# A-level error lines through /dev/kmsg; they should appear on screen in
# Chinese while the serial console keeps English.
if [ -f /ozhtty_i18n.ko ]; then
	insmod /ozhtty_i18n.ko
	echo 'i2c_hid_acpi i2c-ELAN1203:00: failed to reset device: -110' > /dev/kmsg
	echo 'nvme nvme0: I/O tag 12 (0014) QID 3 timeout, disable controller' > /dev/kmsg
	echo 'usb 3-2: unable to enumerate USB device' > /dev/kmsg
	echo 'usb 1-1: Cannot enable. Maybe the USB cable is bad?' > /dev/kmsg
	echo 'EXT4-fs error (device sda1): ext4_journal_check_start:83: comm kworker/u16:3: e2fsck requested' > /dev/kmsg
	echo 'XFS (sdb2): Filesystem has been shut down due to log error (0x5).' > /dev/kmsg
	echo 'FAT-fs (sdc1): Filesystem has been set read-only' > /dev/kmsg
	echo 'nfs-3: server 192.168.1.10 not responding, timed out' > /dev/kmsg
	echo 'i915 0000:00:02.0: GPU HANG: ecode 9:1:00000000' > /dev/kmsg
	echo 'EXT4-fs (sda2): Remounting filesystem read-only' > /dev/kmsg
	# batch 4 additions (regression baseline grows every batch)
	echo 'I/O error, dev sda, sector 2048 op 0x1:(READ) flags 0x80700 phys_seg 1 prio class 0' > /dev/kmsg
	echo '[drm:intel_gt_reset] *ERROR* GT0: Failed to reset chip' > /dev/kmsg
	echo 'sd 2:0:0:0: [sda] Unit Not Ready' > /dev/kmsg
	echo 'ata1: hardreset failed' > /dev/kmsg
	echo 'ata1.00: reset failed (errno=-5), retrying in 5 secs' > /dev/kmsg
	echo 'md/raid1:md126: Disk failure on sdb, disabling device.
md/raid1:md126: Operation continuing on 1 devices.' > /dev/kmsg
	echo 'e1000e 0000:00:1f.6 eth0: Reset adapter unexpectedly' > /dev/kmsg
	echo 'r8169 0000:03:00.0 eth1: PCI error (cmd = 0x0003, status_errs = 0x0001)' > /dev/kmsg
	# glyph-fallback observation: rare CJK beyond the bitmap font range
	echo '字形兜底观察: 龘𪚥𰻝𰻞 ✗→←『』・全角'
fi
exec setsid cttyhack sh
EOF
chmod 755 "$WORK/initramfs/init"

# ---------- zh: random sample messages for the test shell ----------
# Derived from the translation catalogue at build time: every msgid with its
# placeholders replaced by a dummy value (same parser as the table generator),
# so each sample matches its own entry.  `zh [count]` feeds random lines back
# to /dev/kmsg and the kernel translates them on the console path.
I18N=$TREE/../../../i18n
PO=$I18N/po/ozhtty-zh_CN.po
if [ -f "$PO" ]; then
	command -v python3 >/dev/null 2>&1 \
	  || { echo "ERROR: python3 is needed to generate the zh samples" >&2; exit 1; }
	python3 "$I18N/tools/gen-samples.py" "$PO" "$WORK/initramfs/zh-msgs.txt"
	cat > "$WORK/initramfs/bin/zh" <<'EOF'
#!/bin/sh
# zh [条数] —— 随机注入若干条翻译表里的内核消息样例（/zh-msgs.txt）。
# 样例经 /dev/kmsg 进入内核，由内核按正常控制台路径输出、KIF 翻译成中文，
# 与启动日志同一条路、同样的样子（带内核时间戳）。
# 用法: zh          随机 20~100 条
#       zh 500     指定 500 条（上限 2000）
F=/zh-msgs.txt
[ -r "$F" ] || { echo "zh: 缺少 $F"; exit 1; }
total=$(wc -l < "$F")
case "${1:-}" in
	''|*[!0-9]*) n=$((20 + RANDOM % 81)) ;;
	*) n=$1 ;;
esac
[ "$n" -gt 2000 ] && n=2000
echo "zh: 注入 $n 条内核消息样例（翻译表共 $total 条；语言开关为 0 时显示英文）"
awk -v n="$n" -v seed=$((RANDOM * 32768 + RANDOM)) '
	BEGIN { srand(seed) }
	{ a[NR] = $0 }
	END { for (i = 0; i < n; i++) print a[int(rand() * NR) + 1] }
' "$F" | while IFS= read -r msg; do
	printf '%b\n' "$msg" > /dev/kmsg
done
EOF
	chmod 755 "$WORK/initramfs/bin/zh"
else
	echo "note: $PO not found, the zh command is left out"
fi

# optional: translation LKM (source/i18n/src relative to source/kernel/tree/<kver>)
LKM=$TREE/../../../i18n/src/ozhtty_i18n.ko
if [ -f "$LKM" ]; then
    cp "$LKM" "$WORK/initramfs/ozhtty_i18n.ko"
    echo "initramfs: bundling $(basename "$LKM")"
fi

( cd "$WORK/initramfs" && find . | cpio -o -H newc --quiet | gzip -9 ) > "$INITRD"

# ---------- kernel copy + shared boot args ----------
cp "$BZIMAGE" "$WORK/iso/boot/vmlinuz-ozhtty"
KERNEL_ARGS="root=/dev/ram0 rdinit=/init console=ttyS0,115200n8 console=tty0"

# ---------- BIOS: grub core on ISO9660 (prefix (cd)), cfg on the CD ----------
cat > "$WORK/iso/boot/grub/grub.cfg" <<EOF
set timeout=5
set default=0
menuentry "ozhtty $KVER 中文TTY测试 (ozhtty.lang=zh_CN)" {
	linux /boot/vmlinuz-ozhtty $KERNEL_ARGS ozhtty.lang=zh_CN
	initrd /boot/initramfs-ozhtty.img
}
menuentry "ozhtty $KVER 英文对照 (无翻译)" {
	linux /boot/vmlinuz-ozhtty $KERNEL_ARGS
	initrd /boot/initramfs-ozhtty.img
}
EOF
grub-mkimage -O i386-pc -o "$WORK/core.img" -p '(cd)/boot/grub' \
	biosdisk iso9660 linux linux16 gzio echo test search_label \
	part_msdos part_gpt normal boot terminal
cat /usr/lib/grub/i386-pc/cdboot.img "$WORK/core.img" > "$WORK/iso/boot/grub/eltorito.img"

# ---------- UEFI: fully standalone grub with kernel+initrd embedded ----------
cat > "$WORK/efi-embed.cfg" <<EOF
set timeout=5
set default=0
menuentry "ozhtty $KVER 中文TTY测试 (ozhtty.lang=zh_CN)" {
	linux (memdisk)/boot/vmlinuz-ozhtty $KERNEL_ARGS ozhtty.lang=zh_CN
	initrd (memdisk)/boot/initramfs-ozhtty.img
}
menuentry "ozhtty $KVER 英文对照 (无翻译)" {
	linux (memdisk)/boot/vmlinuz-ozhtty $KERNEL_ARGS
	initrd (memdisk)/boot/initramfs-ozhtty.img
}
EOF
grub-mkstandalone -O x86_64-efi -o "$WORK/bootx64.efi" \
	"boot/grub/grub.cfg=$WORK/efi-embed.cfg" \
	"boot/vmlinuz-ozhtty=$WORK/iso/boot/vmlinuz-ozhtty" \
	"boot/initramfs-ozhtty.img=$INITRD"

# El Torito EFI partition image (FAT) holding the standalone EFI binary
EFIIMG=$WORK/iso/boot/grub/efi.img
mformat -i "$EFIIMG" -C -T 65536 -h 255 -s 63 ::
mmd -i "$EFIIMG" ::/EFI ::/EFI/boot
mcopy -i "$EFIIMG" "$WORK/bootx64.efi" ::/EFI/boot/bootx64.efi

# ---------- assemble hybrid ISO ----------
# BIOS: GRUB cdboot El Torito ( Ventoy maps the ISO as virtual CD and boots it).
# isohybrid only patches isolinux boot images, so GRUB ISOs skip it — raw dd
# boot on BIOS is not provided; Ventoy (BIOS via mapping / UEFI via ESP) and
# UEFI firmware need no isohybrid.
genisoimage -quiet -R -J -V OZHTTY -o "$OUT" \
	-b boot/grub/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table \
	-eltorito-alt-boot -e boot/grub/efi.img -no-emul-boot \
	"$WORK/iso"
if ! isohybrid --uefi "$OUT" 2>/dev/null; then
	echo "note: skipped isohybrid (GRUB cdboot ISOs lack isolinux hybrid signature; harmless for Ventoy/UEFI)"
fi

echo "==== 产物 ===="
ls -la "$OUT"
echo "Ventoy 使用: 把 ISO 拷进 Ventoy U 盘根目录，启动后选它即可"
