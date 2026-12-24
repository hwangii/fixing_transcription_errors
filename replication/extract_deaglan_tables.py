"""Write the paper's figures/deaglan_*.tex from the linkage tables.

Each linkage table (written by LINKAGE/code, Deaglan's code as fixed in this
repo) is a complete table float with its own caption and label. The paper
supplies its own caption (the HLINK caption says "all men"; the denominator is
men AND women aged 8+), so only the tabular is taken. This script does
mechanically what was done by hand on 2026-10-12.

The committed reference copies live in the paper repo's linkage_tables/
(since 2026-10-19, when the fixes in replication/fix_effects_2026-10-19.md
were adopted). deaglan_results/current/ keeps Deaglan's original output,
frozen, as the historical record.

    # default: extract from the committed copies, linkage_tables/
    python replication/extract_deaglan_tables.py

    # after a rerun on machine B: compare the regenerated tables with the
    # committed ones, then extract
    python replication/extract_deaglan_tables.py --regenerated F:/Deaglan/Census_Transcriptions/output/tables

    # test: change nothing, only report whether figures/ would change
    python replication/extract_deaglan_tables.py --check

With --regenerated, two separate checks run:

1. REPRODUCTION. All seven tables (ABE/JW and HLINK, full, restricted and
   non-target (since 2026-11-18), and mortality) are compared with the committed copies by SHA-256 of their raw
   bytes, and both hashes are printed. (Review 2026-10-19: the first version
   compared four tables, as text.)
2. EXTRACTION. A table whose regenerated text equals the committed copy is
   extracted from the committed copy, so figures/ does not change. A table
   that differs is extracted from the regenerated file, and its header names
   that file. So, as on machine A, a changed figures/deaglan_*.tex in the paper
   repo means the table did NOT reproduce. Line endings are ignored here only:
   git stores both copies with LF.

Exit status: 0 if every table reproduced and (with --check) figures/ is
unchanged; 1 otherwise. Standard library only.
"""

import argparse
import hashlib
import socket
import sys
import tomllib
from pathlib import Path

# 2026-12-16: the ABE columns of abe_jw / abe_jw_restricted are the v26 links
# (author's decision), written by MATCHING/v26_abe_columns.py from the tracked
# MATCHING/results/v26_abe_columns.tex. Applying the same splice here keeps
# this extraction from reverting them; the Jaro-Winkler columns still come
# from Deaglan's tables.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "MATCHING"))
import v26_abe_columns  # noqa: E402
# 2026-12-24: the Jaro-Winkler columns move the same way, from machine B's v26
# JW rerun (LINKAGE/code/01_abe_jw/v26_jw_columns.py, LINKAGE/results/
# v26_jw_columns.tex), and the mortality table (Table 12) is taken from the
# tracked v26 table LINKAGE/results/linkage_table_mortality_bunmd_v26.tex
# (05_make_linkage_table.do with mort_tag _v26) instead of linkage_tables/.
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "LINKAGE" / "code" / "01_abe_jw"))
import v26_jw_columns  # noqa: E402
MORT_V26 = Path(__file__).resolve().parent.parent / "LINKAGE" / "results" / "linkage_table_mortality_bunmd_v26.tex"

HERE = Path(__file__).resolve().parent
TABLES = ["abe_jw", "abe_jw_restricted", "hlink", "hlink_restricted", "mortality_bunmd",
          # Non-target records, Panel A only (2026-11-18, review/handoff_nontarget_machineB.md)
          "abe_jw_nontarget", "hlink_nontarget"]
ALL_TABLES = TABLES
COMMITTED = "linkage_tables"


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check_reproduction(paper, regenerated):
    """SHA-256 of raw bytes, regenerated vs committed, for every table."""
    print(f"reproduction (SHA-256 of raw bytes), {regenerated} vs {COMMITTED}/:")
    ok = True
    for name in ALL_TABLES:
        fname = f"linkage_table_{name}.tex"
        committed, regen = paper / COMMITTED / fname, regenerated / fname
        if not regen.exists():
            print(f"  MISSING     {fname}")
            ok = False
            continue
        if not committed.exists():
            # A new table not yet copied into linkage_tables/ (review 2026-11-18)
            print(f"  NOT COMMITTED {fname}: not in {COMMITTED}/ yet")
            ok = False
            continue
        a, b = sha256(regen), sha256(committed)
        same = a == b
        ok &= same
        print(f"  {'IDENTICAL' if same else 'DIFFERS  '}   {fname}")
        print(f"      regenerated {a}")
        print(f"      committed   {b}")
    print(f"  => {'all ' + str(len(ALL_TABLES)) + ' tables byte-identical' if ok else 'NOT all tables reproduced'}")
    # Codex 2026-12-24_110623 #4: the hash above is of the pre-v26 mortality
    # table. Unless --no-v26-mortality is given, the draft gets MORT_V26
    # instead, which this check does not cover; say so rather than imply it.
    print(f"  NOTE: the draft's mortality table comes from {MORT_V26.name} (tracked, v26),")
    print("        not checked here: regenerate it with 05_make_linkage_table.do (global mort_tag _v26)")
    print("        and confirm `git diff` shows no change.")
    return ok

HEADER = [
    "% EXTRACTED MECHANICALLY from {source} -- DO NOT EDIT BY HAND.",
    "% Tabular only. Deaglan's file is a complete table float; its caption and",
    "% label stay there. The paper supplies its own caption and notes (until",
    "% 2026-11-15 the HLINK caption also misstated that table's denominator; see",
    "% deaglan_results/current/PROVENANCE.md, Q3, and linkage_tables/README.md).",
]


def read(path):
    """Text with LF line endings, and the line ending the file itself uses."""
    raw = path.read_bytes().decode("utf-8")
    eol = "\r\n" if "\r\n" in raw else "\n"
    return raw.replace("\r\n", "\n"), eol


def tabular(text, path):
    lines = text.split("\n")
    starts = [i for i, l in enumerate(lines) if l.startswith(r"\begin{tabular}")]
    ends = [i for i, l in enumerate(lines) if l.startswith(r"\end{tabular}")]
    if len(starts) != 1 or len(ends) != 1 or ends[0] < starts[0]:
        sys.exit(f"{path}: expected exactly one tabular, found {len(starts)} begin / {len(ends)} end")
    return lines[starts[0]:ends[0] + 1]


def build(source_label, body, eol):
    lines = [h.format(source=source_label) for h in HEADER] + body
    return eol.join(lines) + eol


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--paper-repo", type=Path)
    ap.add_argument("--regenerated", type=Path, help="folder holding a fresh run's linkage_table_*.tex")
    ap.add_argument("--check", action="store_true", help="write nothing; report what would change")
    ap.add_argument("--no-v26-abe", action="store_true",
                    help="leave the ABE columns as extracted (pre-v26), to reproduce the draft before 2026-12-16")
    ap.add_argument("--no-v26-jw", action="store_true",
                    help="leave the Jaro-Winkler columns as extracted (pre-v26), to reproduce the draft before 2026-12-24")
    ap.add_argument("--no-v26-mortality", action="store_true",
                    help="extract the mortality table from linkage_tables/ (pre-v26), to reproduce the draft before 2026-12-24")
    args = ap.parse_args()

    paper = args.paper_repo
    if paper is None:
        registry = tomllib.loads((HERE / "claims.toml").read_text(encoding="utf-8"))
        host = socket.gethostname()
        try:
            paper = Path(registry["machines"][host]["paper_repo"])
        except KeyError:
            sys.exit(f"no paper_repo for machine {host} in claims.toml [machines]; pass --paper-repo")

    failed = False
    if args.regenerated:
        failed |= not check_reproduction(paper, args.regenerated)
        print("extraction into figures/:")
    for name in TABLES:
        fname = f"linkage_table_{name}.tex"
        committed = paper / COMMITTED / fname
        if not committed.exists():
            # A new table not yet copied into linkage_tables/ (review 2026-11-18):
            # report it instead of crashing; extract from the regenerated file if given.
            failed = True
            regen = args.regenerated / fname if args.regenerated else None
            if regen is None or not regen.exists():
                print(f"  MISSING     {fname}: not in {COMMITTED}/" + (f" or {args.regenerated}" if args.regenerated else ""))
                continue
            print(f"  not committed: {fname} -- extracting from the regenerated file")
            rtext, eol = read(regen)
            source_label, text, ref = regen.as_posix(), rtext, regen
        else:
            ctext, eol = read(committed)
            source_label, text, ref = f"{COMMITTED}/{fname}", ctext, committed

        if args.regenerated and committed.exists():
            regen = args.regenerated / fname
            if not regen.exists():
                print(f"  MISSING     {fname}: not in {args.regenerated}")
                failed = True
                continue
            rtext, _ = read(regen)
            if rtext != ctext:
                print(f"  text differs: {fname} -- extracting from the regenerated file")
                source_label, text = regen.as_posix(), rtext
                failed = True

        if name == "mortality_bunmd" and not args.no_v26_mortality:
            if not MORT_V26.exists():
                sys.exit(f"{MORT_V26} not found: pull machine B's results, or pass --no-v26-mortality")
            # Keep the committed figure's line endings; only the numbers change.
            text, _ = read(MORT_V26)
            source_label, ref = "LINKAGE/results/linkage_table_mortality_bunmd_v26.tex (v26)", MORT_V26

        target = paper / "figures" / f"deaglan_{name}.tex"
        new = build(source_label, tabular(text, ref), eol)
        if name in v26_abe_columns.BY_NAME and not args.no_v26_abe:
            if not v26_abe_columns.SRC.exists():
                sys.exit(f"{v26_abe_columns.SRC} not found: pull machine A's results, or pass --no-v26-abe")
            new = v26_abe_columns.splice(new, v26_abe_columns.BY_NAME[name],
                                         v26_abe_columns.read_raw(), f"deaglan_{name}")
        if name in v26_jw_columns.BY_NAME and not args.no_v26_jw:
            if not v26_jw_columns.SRC.exists():
                sys.exit(f"{v26_jw_columns.SRC} not found: pull machine B's results, or pass --no-v26-jw")
            new = v26_jw_columns.splice(new, v26_jw_columns.BY_NAME[name],
                                        v26_jw_columns.read_raw(), f"deaglan_{name}")
        old = target.read_bytes().decode("utf-8") if target.exists() else None
        same = old == new
        if args.check:
            print(f"  {'unchanged' if same else 'WOULD CHANGE'}  figures/{target.name}")
            failed |= not same
        elif not same:
            target.write_bytes(new.encode("utf-8"))
            print(f"  wrote       figures/{target.name}")
        else:
            print(f"  unchanged   figures/{target.name}")

    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
