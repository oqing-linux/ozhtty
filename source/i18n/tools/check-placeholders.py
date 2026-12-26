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

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ozhtty_po import SPEC_RE, ARG_CLASS, parse_po  # noqa: E402

# %p followed by a letter is a kernel pointer extension (%pg, %pV, %pS, ...);
# our matcher parses %p as one specifier and the letter becomes a literal.
_PX_RE = re.compile(r"%p[A-Za-z]")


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

    # Kernel pointer extensions (%pg, %pV, %pS, ...) render as plain values;
    # our matcher parses %p as one specifier, so a trailing letter would
    # become a literal and silently break the template.  In a
    # formatted-text msgid/msgstr the rendered value is captured with %s.
    for name, text in (("msgid", msgid), ("msgstr", msgstr)):
        m = _PX_RE.search(text)
        if m:
            problems.append(
                f"{name}: pointer extension {m.group(0)} unsupported; match "
                "the rendered value with %s (msgid matches formatted text)")
            return problems

    src = spec_sequence(msgid)
    dst = spec_sequence(msgstr)
    src_numbered = any(n is not None for _, n in src)
    dst_numbered = any(n is not None for _, n in dst)

    # A numbered msgstr may repeat a specifier, so its total count can
    # exceed the msgid's; the coverage check below enforces completeness.
    if len(src) != len(dst) and not dst_numbered:
        problems.append(f"argument count {len(dst)} != {len(src)}")
        return problems

    def eff_classes(seq):
        """Classes in argument order: numbered specs sorted by their number
        (repeats deduplicated), unnumbered specs keep textual order."""
        if seq and all(n is not None for _, n in seq):
            seen = {}
            for c, n in seq:
                seen.setdefault(n, c)
            return [seen[k] for k in sorted(seen)]
        return [c for c, _ in seq]

    if src_numbered or dst_numbered:
        for name, seq in (("msgid", src), ("msgstr", dst)):
            if any(n is not None for _, n in seq):
                if any(n is None for _, n in seq):
                    problems.append(
                        f"{name}: mixed numbered and unnumbered specifiers")
                    return problems
                if name == "msgid" and sorted(
                        n for _, n in seq) != list(range(1, len(seq) + 1)):
                    problems.append(f"{name}: numbered specifier sequence invalid")
                    return problems
        if dst_numbered:
            # msgstr may repeat a numbered specifier (the runtime re-emits
            # the captured span) in any order; every msgid argument must be
            # referenced at least once.
            seen = {n for _, n in dst}
            if seen != set(range(1, len(src) + 1)):
                problems.append("numbered specifier coverage invalid")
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
