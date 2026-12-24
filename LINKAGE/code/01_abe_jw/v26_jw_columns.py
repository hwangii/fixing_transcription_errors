"""Put the v26 Jaro-Winkler columns into the draft's ABE / Jaro-Winkler tables (2026-12-24).

    python LINKAGE/code/01_abe_jw/v26_jw_columns.py <paper repo>

The JW counterpart of machine A's MATCHING/v26_abe_columns.py. The paper repo's
figures/deaglan_abe_jw.tex (all records) and deaglan_abe_jw_restricted.tex
(target records) show Jaro-Winkler (columns 2-3) and ABE (4-5) side by side.
A moved the ABE columns to the v26 links on 2026-12-16; this moves the JW
columns the same way (Old = Old (v26), New = Target-only (v26)), now that
machine B's v26 JW rerun is scored.

It replaces only the JW cells, from LINKAGE/results/v26_jw_columns.tex, which
LINKAGE/code/01_abe_jw/v26_score_jw_links.do writes only after checking that
its code reproduces the printed (pre-v26) JW Panel A and Panel B from
Deaglan's link files. Every row it expects must be found exactly once, so a
changed layout stops it rather than leaving a cell unreplaced. Running it
twice gives the same file. Each new cell keeps the old cell's width, so only
the numbers change in a diff. replication/extract_deaglan_tables.py calls
splice() too, so a re-extraction does not revert the JW columns.
"""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
SRC = REPO / "LINKAGE" / "results" / "v26_jw_columns.tex"
TABLES = {"Full": "figures/deaglan_abe_jw.tex", "Restr": "figures/deaglan_abe_jw_restricted.tex"}
# extract_deaglan_tables.py's table names -> sample
BY_NAME = {"abe_jw": "Full", "abe_jw_restricted": "Restr"}
MARK = "% JW COLUMNS (2-3) REPLACED BY LINKAGE/code/01_abe_jw/v26_jw_columns.py"
# The sentence machine A's ABE splice note ends with; true until this splice.
ABE_NOTE_TAIL = ("The Jaro-Winkler columns are{nl}"
                 "% still the pre-v26 extraction from Deaglan's package.{nl}")

# Panel A: label at line start -> (key suffix, kind)
PANEL_A = {
    r"Match Rate (\%)": ("Rate", "pct2"),
    r"MI Match Rate (\%)": ("Mi", "pct2"),
    "Verified Correct": ("Ver", "int"),
    "Unverifiable": ("Unv", "int"),
    "Directly Contradicted": ("Con", "int"),
    r"Recall (\%)": ("Recall", "pct2"),
}
# Panel B: (section, label) -> key suffix
PANEL_B = {
    ("Added", r"\quad (Good) Verified Correct"): "Ver",
    ("Added", r"\quad (Neutral) Unverifiable"): "Unv",
    ("Added", r"\quad (Bad) Directly Contradicted"): "Con",
    ("Removed", r"\quad (Bad) Verified Correct"): "Ver",
    ("Removed", r"\quad (Neutral) Unverifiable"): "Unv",
    ("Removed", r"\quad (Good) Directly Contradicted"): "Con",
}
MULTI = re.compile(r"^(\s*\\multicolumn\{2\}\{c\}\{)(.*)(\}\s*)$")


def read_raw(src=SRC):
    raw = {}
    for line in Path(src).read_text(encoding="utf-8").splitlines():
        m = re.match(r"\\newcommand\{\\(\w+)\}\{[^}]*\}% raw=(\S+)$", line)
        if m:
            if m.group(1) in raw:
                sys.exit(f"{src}: {m.group(1)} twice")
            raw[m.group(1)] = float(m.group(2))
    return raw


def fmt(v, kind):
    if kind == "int":
        if v != int(v):
            sys.exit(f"non-integer count {v}")
        return f"{int(v):,}"
    return f"{v:.2f}"


def cell(old, value):
    """`value` right-aligned in the old cell's width, as the extraction has it."""
    lead = len(old) - len(old.lstrip(" "))
    width = len(old.strip())
    s = " " * lead + f"{value:>{width}}"
    return s.ljust(len(old)) if len(s) <= len(old) else s + " "


def splice(text, S, raw, where):
    """Return `text` (one deaglan_abe_jw table) with its JW cells set from
    `raw` for sample S ("Full" or "Restr"), keeping its line endings."""
    seen = {}
    section = None
    out = []
    for line in text.split("\n"):
        body = line.rstrip("\r")
        cr = line[len(body):]
        if r"\textit{\quad Added}" in body:
            section = "Added"
        elif r"\textit{\quad Removed}" in body:
            section = "Removed"
        elif r"\textit{Panel A" in body:
            section = "A"
        cells = body.split("&")
        label = cells[0].strip()
        if section == "A" and label in PANEL_A and len(cells) == 5:
            suf, kind = PANEL_A[label]
            cells[1] = cell(cells[1], fmt(raw[f"jw{S}Old{suf}"], kind))
            cells[2] = cell(cells[2], fmt(raw[f"jw{S}New{suf}"], kind))
            body = "&".join(cells)
            seen[("A", label)] = seen.get(("A", label), 0) + 1
        elif (section, label) in PANEL_B and len(cells) == 3:
            m = MULTI.match(cells[1])
            if not m:
                sys.exit(f"{where}: JW cell of '{label}' is not a \\multicolumn{{2}}{{c}}{{...}}")
            suf = PANEL_B[(section, label)]
            n = raw[f"jw{S}{section}{suf}"]
            tot = raw[f"jw{S}{section}Total"]
            cells[1] = m.group(1) + f"{int(n):>9,} ({100 * n / tot:4.1f}\\%)" + m.group(3)
            body = "&".join(cells)
            seen[(section, label)] = seen.get((section, label), 0) + 1
        out.append(body + cr)
    want = [("A", k) for k in PANEL_A] + list(PANEL_B)
    bad = [k for k in want if seen.get(k) != 1]
    if bad:
        sys.exit(f"{where}: rows not found exactly once: {bad}")
    text = "\n".join(out)
    if MARK not in text:
        nl = "\r\n" if "\r\n" in text else "\n"
        tail = ABE_NOTE_TAIL.format(nl=nl)
        if tail in text:
            text = text.replace(tail, f"The Jaro-Winkler columns: see below.{nl}")
        note = (f"{MARK}{nl}% from LINKAGE/results/v26_jw_columns.tex (v26_score_jw_links.do), 2026-12-24:{nl}"
                f"% Old = Old (v26), New = Target-only (v26), machine B's v26 JW rerun.{nl}")
        i = text.index(r"\begin{tabular}")
        text = text[:i] + note + text[i:]
    return text


def main(paper):
    raw = read_raw()
    for S, rel in TABLES.items():
        p = paper / rel
        # newline="": keep the file's own line endings, so only the replaced
        # cells show in the diff.
        with open(p, encoding="utf-8", newline="") as fh:
            text = fh.read()
        new = splice(text, S, raw, rel)
        with open(p, "w", encoding="utf-8", newline="") as fh:
            fh.write(new)
        print(f"{rel}: JW columns {'replaced' if new != text else 'unchanged'}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python LINKAGE/code/01_abe_jw/v26_jw_columns.py <paper repo>")
    main(Path(sys.argv[1]))
