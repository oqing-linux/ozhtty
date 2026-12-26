#!/bin/bash
# Boot the ozhtty test ISO headless in qemu, wait, then capture the display
# (HMP screendump -> PPM) and the English serial log for verification.
#
# Usage: qemu-iso-test.sh [bios|uefi] [iso-path]
#   needs: qemu-system-x86, socat, ovmf (for uefi mode)
# Outputs: /tmp/ozhtty-qemu-<mode>.ppm, /tmp/ozhtty-qemu-<mode>-serial.log
# Convert the PPM for viewing:  python3 -c "from PIL import Image;
#   Image.open('/tmp/ozhtty-qemu-bios.ppm').save('/tmp/x.png')"
set -eu
MODE=${1:-bios}
if [ -n "${2:-}" ]; then
	ISO=$2
else
	TDIR=$(cd "$(dirname "$0")/.." && pwd)/kernel/tree
	ISO=$(ls -t "$TDIR"/ozhtty-*-ttytest.iso 2>/dev/null | head -1 || true)
fi
[ -n "$ISO" ] && [ -f "$ISO" ] || { echo "ERROR: ISO not found (run ./build.sh iso first, or pass iso-path)" >&2; exit 1; }

if [ "$MODE" = uefi ]; then
	cp ${OVMF:-/usr/share/OVMF}/OVMF_VARS_4M.fd /tmp/OVMF_VARS_test.fd
	EXTRA=(-drive if=pflash,format=raw,readonly=on,file=${OVMF:-/usr/share/OVMF}/OVMF_CODE_4M.fd
	       -drive if=pflash,format=raw,file=/tmp/OVMF_VARS_test.fd)
else
	EXTRA=()
fi

rm -f /tmp/ozhtty-qemu-$MODE.mon
qemu-system-x86_64 -m 2048 -device virtio-vga -cdrom "$ISO" -boot d \
	-display none -serial file:/tmp/ozhtty-qemu-$MODE-serial.log \
	-monitor unix:/tmp/ozhtty-qemu-$MODE.mon,server,nowait "${EXTRA[@]}" &
QPID=$!
sleep 50
printf 'screendump /tmp/ozhtty-qemu-%s.ppm\nquit\n' "$MODE" \
	| socat - UNIX-CONNECT:/tmp/ozhtty-qemu-$MODE.mon >/dev/null 2>&1 \
	|| printf 'screendump /tmp/ozhtty-qemu-%s.ppm\nquit\n' "$MODE" \
	| nc -U /tmp/ozhtty-qemu-$MODE.mon >/dev/null 2>&1
sleep 2
kill $QPID 2>/dev/null || true
wait $QPID 2>/dev/null || true
ls -la /tmp/ozhtty-qemu-$MODE.ppm && echo "TEST $MODE DONE"
