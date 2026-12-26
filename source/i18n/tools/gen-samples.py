#!/usr/bin/env python3
"""Derive ready-to-inject sample kernel messages from the translation catalogue.

The test ISO ships the result as /zh-msgs.txt.  Its `zh [count]` shell command
writes random lines back to /dev/kmsg, so the kernel prints them on the normal
console path and KIF translates them: the same path as the boot-time demo
injections, with the same look (kernel timestamps, Chinese).

Every placeholder of a msgid is replaced with a dummy value.  The split uses
ozhtty_po.split_template(), the parser the table generator uses, so a sample
always matches its own entry.  Output is deterministic: nothing is random at
build time.

Usage: gen-samples.py <in.po> <out.txt>
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ozhtty_po import SPEC_RE, parse_po, split_template  # noqa: E402

# Dummy values, rotated from one placeholder to the next so samples differ.
TOKENS = ["sda1", "3-2", "eth0", "nvme0", "ata1.00", "md126", "ttyS0",
          "sdb2", "1-1", "0000:00:1f.6", "kworker/u16:3", "/dev/sda1"]
NUMBERS = [12, 3, 2048, 110, 5, 4096, 256, 1, 42, 65536]


def pad(text, flags, width):
    """Pad @text to the printf field width, keeping any sign / 0x prefix."""
    if not width or width == "*":
        return text
    width = int(width)
    if "0" not in flags:
        return text.rjust(width)
    if text[:2] in ("0x", "0X"):
        prefix = text[:2]
    else:
        prefix = text[:1] if text[:1] in "+-" else ""
    return prefix + text[len(prefix):].rjust(width - len(prefix), "0")


def number(raw, k):
    """Format NUMBERS[k] the way the printf specifier @raw prints it."""
    m = SPEC_RE.match(raw)
    flags, width, conv = m.group(2), m.group(3), m.group(6)
    value = NUMBERS[k % len(NUMBERS)]
    if conv in "diu":
        text = str(value)
    elif conv == "o":
        text = format(value, "o")
    else:
        text = format(value, "X" if conv == "X" else "x")
        if "#" in flags:
            text = ("0X" if conv == "X" else "0x") + text
    if conv in "di" and "+" in flags:
        text = "+" + text
    return pad(text, flags, width)


def sample(msgid, index):
    """Return the msgid with its placeholders filled, or None if unsupported."""
    parts = []
    k = index
    for kind, val in split_template(msgid):
        conv = val["conv"] if kind == "spec" else None
        if kind == "lit":
            parts.append(val)
        elif conv in "sp":
            parts.append(TOKENS[k % len(TOKENS)])
        elif conv == "c":
            parts.append("A")
        elif conv in "diouxX":
            parts.append(number(val["raw"], k))
        else:
            return None
        k += 1
    return "".join(parts)


def main(argv):
    if len(argv) != 3:
        print(f"usage: {argv[0]} <in.po> <out.txt>", file=sys.stderr)
        return 2

    po_path, out_path = Path(argv[1]), Path(argv[2])
    lines, skipped, index = [], [], 0
    for lineno, msgid, msgstr in parse_po(po_path):
        if not msgid or not msgstr or msgstr == msgid:
            continue  # catalogue header or untranslated entry
        # The shell's printf adds the line terminator; keep any further
        # newlines of a multi-line message as part of the sample.
        if msgid.endswith("\n"):
            msgid = msgid[:-1]
        text = sample(msgid, index)
        index += 1
        # One physical line per sample: escape for the shell's printf '%b'.
        if text is not None:
            text = (text.replace("\\", "\\\\").replace("\n", "\\n")
                        .replace("\t", "\\t"))
            if any(ord(ch) < 0x20 or ch == "\x7f" for ch in text):
                text = None
        if text is None:
            skipped.append((lineno, msgid))
            continue
        lines.append(text)

    for lineno, msgid in skipped:
        print(f"warning: line {lineno}: no sample for: {msgid!r}", file=sys.stderr)
    out_path.write_text("".join(line + "\n" for line in lines), encoding="utf-8")
    print(f"gen-samples: {len(lines)} samples -> {out_path}")
    return 0 if lines else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
