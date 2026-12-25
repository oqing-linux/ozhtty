#!/usr/bin/env python3
"""ozhtty translation-table placeholder validator (technical doc 4.2.5).

Parses gettext PO files and compares the printf-style format specifiers
of msgid against msgstr: count, type and relative order must match.
Numbered reorderings (%1$s) are recognized and allowed as long as the
specifier sequence is a permutation consistent with the original.

Exit status 0 = all entries valid; 1 = violations found; 2 = usage error.
"""
import re
import sys
from pathlib import Path

# printf-style specifier:
#   %[num$][flags][width][.precision][length]conversion
# Kernel printk strings rely on length modifiers (%lu, %lX, %zu, %llu),
# so they are part of the parsed specifier and of the comparison class.
SPEC_RE = re.compile(
    r"%(?:(\d+)\$)?([-+ #0']*)(\*|\d+)?(?:\.(\*|\d*))?"
    r"(hh|ll|[hlLzjt])?([diouxXeEfFgGaAcspn%])"
)

# conversion classes that consume an argument, and their compatibility class
ARG_CLASS = {
    "d": "int", "i": "int", "u": "int", "o": "int", "x": "int", "X": "int",
    "e": "float", "E": "float", "f": "float", "F": "float",
    "g": "float", "G": "float", "a": "float", "A": "float",
    "c": "char", "s": "str", "p": "ptr", "n": "ptr",
}


def parse_po(path):
    """Yield (lineno, msgid, msgstr) triples from a PO file."""
    entries, cur_id, cur_str, state = [], [], [], None
    lineno = 0

    def flush():
        if state == "id" or state == "str":
            entries.append((lineno, "".join(cur_id), "".join(cur_str)))

    with open(path, encoding="utf-8") as fh:
        for line in fh:
            lineno += 1
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line == "msgid" or line.startswith("msgid "):
                flush()
                cur_id, cur_str, state = [], [], "id"
                rest = line[6:].strip()
                if rest:
                    cur_id.append(_unquote(rest))
                continue
            if line == "msgstr" or line.startswith("msgstr "):
                rest = line[6:].strip()
                if rest:
                    cur_str.append(_unquote(rest))
                state = "str"
                continue
            if line.startswith('"'):
                (cur_id if state == "id" else cur_str).append(_unquote(line))
                continue
    flush()
    return entries


def _unquote(s):
    return s.strip('"') if s.startswith('"') else ""


def spec_sequence(text):
    """Return list of (class, num) for every argument consumed, in order.

    The class carries the length modifier when present (e.g. "int/l"), so
    %lu vs %u or %llu vs %lu are reported as mismatches.  A '*' width or
    precision consumes an extra int argument; '%%' and '%n' are skipped.
    num is None unless explicitly numbered (%1$s).
    """
    out = []
    for m in SPEC_RE.finditer(text):
        num, _flags, width, prec, length, conv = m.groups()
        if conv == "%" or conv == "n":
            continue
        cls = ARG_CLASS.get(conv, conv)
        if length:
            cls = f"{cls}/{length}"
        stars = (width == "*") + (prec == "*")
        if num is None:
            out.extend([("int", None)] * stars)
            out.append((cls, None))
        else:
            # Numbered value parameter; dynamic width together with
            # numbering is not verifiable, flag it distinctly.
            out.extend([("*", None)] * stars)
            out.append((cls, int(num)))
    return out


def check_entry(lineno, msgid, msgstr):
    problems = []
    if not msgstr or msgstr == msgid:
        return problems  # untranslated / identical: nothing to verify

    src = spec_sequence(msgid)
    dst = spec_sequence(msgstr)

    if len(src) != len(dst):
        problems.append(f"argument count {len(dst)} != {len(src)}")
        return problems

    src_numbered = any(n is not None for _, n in src)
    dst_numbered = any(n is not None for _, n in dst)

    def eff_classes(seq):
        """Classes in argument order: numbered specs sorted by their number,
        unnumbered specs keep textual order."""
        if seq and all(n is not None for _, n in seq):
            return [c for c, _ in sorted(seq, key=lambda t: t[1])]
        return [c for c, _ in seq]

    if src_numbered or dst_numbered:
        for name, seq in (("msgid", src), ("msgstr", dst)):
            if any(n is not None for _, n in seq):
                if any(n is None for _, n in seq):
                    problems.append(
                        f"{name}: mixed numbered and unnumbered specifiers")
                    return problems
                if sorted(n for _, n in seq) != list(range(1, len(seq) + 1)):
                    problems.append(f"{name}: numbered specifier sequence invalid")
                    return problems
        if eff_classes(dst) != eff_classes(src):
            problems.append(
                f"argument classes mismatch: {eff_classes(dst)} != {eff_classes(src)}")
    elif [c for c, _ in dst] != [c for c, _ in src]:
        problems.append(f"type/order mismatch: {[c for c, _ in dst]} != {[c for c, _ in src]}")
    return problems


def main(argv):
    if len(argv) < 2:
        print(f"usage: {argv[0]} <file.po> [<file.po> ...]", file=sys.stderr)
        return 2

    failures = 0
    for po in argv[1:]:
        path = Path(po)
        if not path.is_file():
            print(f"ERROR {path}: file not found")
            failures += 1
            continue
        for lineno, msgid, msgstr in parse_po(path):
            for problem in check_entry(lineno, msgid, msgstr):
                failures += 1
                print(f"ERROR {path}:{lineno}: {problem}\n  msgid: {msgid!r}\n  msgstr: {msgstr!r}")

    if failures:
        print(f"ozhtty check-placeholders: {failures} violation(s)")
        return 1
    print("ozhtty check-placeholders: all entries OK")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
