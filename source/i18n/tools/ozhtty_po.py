#!/usr/bin/env python3
"""Shared PO parsing and printf-template utilities for ozhtty i18n tools.

Used by check-placeholders.py and gen-table.py so both agree on how a
kernel format string is split into literals and placeholders.
"""
import re
from pathlib import Path

# printf-style specifier:
#   %[num$][flags][width][.precision][length]conversion
# Kernel printk strings rely on length modifiers (%lu, %lX, %zu, %llu).
SPEC_RE = re.compile(
    r"%(?:(\d+)\$)?([-+ #0']*)(\*|\d+)?(?:\.(\*|\d*))?"
    r"(hh|ll|[hlLzjt])?([diouxXeEfFgGaAcspn%])"
)

# conversion classes that consume an argument
ARG_CLASS = {
    "d": "int", "i": "int", "u": "int", "o": "int", "x": "int", "X": "int",
    "e": "float", "E": "float", "f": "float", "F": "float",
    "g": "float", "G": "float", "a": "float", "A": "float",
    "c": "char", "s": "str", "p": "ptr", "n": "ptr",
}

_ESC = {
    "a": "\a", "b": "\b", "f": "\f", "n": "\n", "r": "\r", "t": "\t",
    "v": "\v", "\\": "\\", '"': '"', "'": "'",
}
_QUOTED_RE = re.compile(r'\s*"((?:[^"\\]|\\.)*)"')


def unescape(s):
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == "\\" and i + 1 < len(s):
            n = s[i + 1]
            if n in _ESC:
                out.append(_ESC[n])
                i += 2
                continue
            if n in "01234567":
                j = i + 1
                k = 0
                while j < len(s) and k < 3 and s[j] in "01234567":
                    j += 1
                    k += 1
                out.append(chr(int(s[i + 1:j], 8)))
                i = j
                continue
            if n == "x":
                j = i + 2
                k = 0
                while j < len(s) and k < 2 and s[j] in "0123456789abcdefABCDEF":
                    j += 1
                    k += 1
                if j > i + 2:
                    out.append(chr(int(s[i + 2:j], 16)))
                    i = j
                    continue
            out.append(n)
            i += 2
            continue
        out.append(c)
        i += 1
    return "".join(out)


def _parse_quoted(line):
    m = _QUOTED_RE.match(line)
    return unescape(m.group(1)) if m else None


def parse_po(path):
    """Return list of (lineno, msgid, msgstr) with gettext escapes decoded."""
    entries, cur_id, cur_str, state, start = [], [], [], None, 0

    def flush():
        nonlocal cur_id, cur_str, state
        if state in ("id", "str"):
            entries.append((start, "".join(cur_id), "".join(cur_str)))
        cur_id, cur_str, state = [], [], None

    with open(path, encoding="utf-8") as fh:
        for lineno, raw in enumerate(fh, 1):
            line = raw.strip()
            if not line:
                flush()
                continue
            if line.startswith("#"):
                continue
            if line.startswith("msgctxt ") or line.startswith("msgid_plural "):
                continue
            if line.startswith("msgid "):
                if state == "str":
                    flush()
                start, state = lineno, "id"
                cur_id.append(_parse_quoted(line[6:]) or "")
                continue
            if line.startswith("msgstr "):
                state = "str"
                cur_str.append(_parse_quoted(line[7:]) or "")
                continue
            if line.startswith('"'):
                val = _parse_quoted(line)
                if val is None:
                    continue
                if state == "id":
                    cur_id.append(val)
                elif state == "str":
                    cur_str.append(val)
                continue
    flush()
    return entries


def split_template(text):
    """Split text into [('lit', str) | ('spec', {'conv': c, 'num': n|None, 'raw': s})].

    '%%' becomes literal '%'; '%n' is dropped (no argument read).
    """
    parts = []
    lit = []
    pos = 0
    for m in SPEC_RE.finditer(text):
        lit.append(text[pos:m.start()])
        conv = m.group(6)
        pos = m.end()
        if conv == "%":
            lit.append("%")
            continue
        if conv == "n":
            continue
        chunk = "".join(lit)
        if chunk:
            parts.append(("lit", chunk))
        lit = []
        num = m.group(1)
        parts.append(("spec", {"conv": conv, "num": int(num) if num else None,
                               "raw": m.group(0)}))
    lit.append(text[pos:])
    tail = "".join(lit)
    if tail:
        parts.append(("lit", tail))
    return parts

