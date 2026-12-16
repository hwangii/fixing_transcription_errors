"""Put the v26 ABE columns into the draft's ABE / Jaro-Winkler tables (2026-12-16).

    python MATCHING/v26_abe_columns.py [<paper repo>]

The paper repo's figures/deaglan_abe_jw.tex (all records) and
deaglan_abe_jw_restricted.tex (target records) were extracted from Deaglan's
package and show Jaro-Winkler and ABE side by side. The author decided on
2026-12-16 that the ABE columns move to the v26 links now (Old = Old (v26),
New = Target-only (v26)), while the Jaro-Winkler columns stay as they are
until machine B's v26 rerun is scored.

This replaces only the ABE cells, from MATCHING/results/v26_abe_columns.tex,
which MATCHING/score_v26_links.do writes after checking that its code
reproduces the printed (pre-v26) ABE columns and Panel B, and that its v26
columns equal Table 4. Every row it expects must be found exactly once, so a
changed layout stops it rather than leaving a cell unreplaced. Running it
twice gives the same file. replication/extract_deaglan_tables.py calls
splice() too, so machine B's extraction does not revert the ABE columns.
"""

import re
import sys
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SRC = REPO / "MATCHING" / "results" / "v26_abe_columns.tex"
TABLES = {"Full": "figures/deaglan_abe_jw.tex", "Restr": "figures/deaglan_abe_jw_restricted.tex"}
# extract_deaglan_tables.py's table names -> sample
BY_NAME = {"abe_jw": "Full", "abe_jw_restricted": "Restr"}
MARK = "% ABE COLUMNS (4-5) REPLACED BY MATCHING/v26_abe_columns.py"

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
ROW_END = re.compile(r"\\\\\s*$")
BS2 = "\\\\"  # the two backslashes that end a LaTeX table row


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


def splice(text, S, raw, where):
    """Return `text` (one deaglan_abe_jw table) with its ABE cells set from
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
            old, new = raw[f"abe{S}Old{suf}"], raw[f"abe{S}New{suf}"]
            if not ROW_END.search(cells[4]):
                sys.exit(f"{where}: no row end on '{label}'")
            cells[3] = f" {fmt(old, kind):>13}         "
            cells[4] = f" {fmt(new, kind):>13}         {BS2}"
            body = "&".join(cells)
            seen[("A", label)] = seen.get(("A", label), 0) + 1
        elif (section, label) in PANEL_B and len(cells) == 3:
            suf = PANEL_B[(section, label)]
            n = raw[f"abe{S}{section}{suf}"]
            tot = raw[f"abe{S}{section}Total"]
            cell = f"{int(n):>9,} ({100 * n / tot:4.1f}\\%)"
            cells[2] = " \\multicolumn{2}{c}{" + cell + "}     " + BS2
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
        note = (f"{MARK}{nl}% from MATCHING/results/v26_abe_columns.tex (score_v26_links.do), 2026-12-16:{nl}"
                f"% Old = Old (v26), New = Target-only (v26). The Jaro-Winkler columns are{nl}"
                f"% still the pre-v26 extraction from Deaglan's package.{nl}")
        i = text.index(r"\begin{tabular}")
        text = text[:i] + note + text[i:]
    return text


def main(paper):
    raw = read_raw()
    for S, rel in TABLES.items():
        p = paper / rel
        # newline="": keep the file's own line endings (CRLF), so only the
        # replaced cells show in the diff.
        with open(p, encoding="utf-8", newline="") as fh:
            text = fh.read()
        new = splice(text, S, raw, rel)
        with open(p, "w", encoding="utf-8", newline="") as fh:
            fh.write(new)
        print(f"{rel}: ABE columns {'replaced' if new != text else 'unchanged'}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python MATCHING/v26_abe_columns.py <paper repo>")
    main(Path(sys.argv[1]))
