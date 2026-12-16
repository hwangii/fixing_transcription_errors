"""Write a SHA-256 manifest of machine A's frozen data inputs, plus the analysis file.

    python replication/hash_inputs.py            # all inputs (about 200 GB; about 20 minutes)
    python replication/hash_inputs.py --check    # recompute and compare with the manifest

The input list is the one run_machineA.do preflights, rebuilt from the same
sources: the state names in config.do ($REP_A_STATES) and the model-output
state codes in run_machineA.do. If either file changes shape, this script
stops rather than hashing a different list. Since 2026-11-10 it also covers
the Sec 4.3 inputs: the three FamilySearch-name link files and the Ancestry
divided files (divided_file<yr>_ans_cleaned/norace*.dta).

The analysis file (temp.dta) is hashed last and labelled as such: a full run
writes it, and only a -SkipRebuild run reads it. Code inputs such as
CODE/label_socio_demo.do are versioned by git and not hashed.

Output: replication/input_manifest.md (tracked). A changed hash means a frozen
input changed since the manifest was written, and every number downstream of
it should be treated as unverified until rerun.
"""

import hashlib
import os
import re
import socket
import sys
import time
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
MANIFEST = REPO / "replication" / "input_manifest.md"

# Machine A's roots, as in config.do's ARTS-ECON-CM block.
SNU = "D:/SNU ECON Dropbox/sam hwang"
F = "F:"


def input_list():
    config = (REPO / "replication" / "config.do").read_text(encoding="utf-8")
    m = re.search(r'^global REP_A_STATES "([^"]+)"', config, re.M)
    if not m:
        sys.exit("config.do: REP_A_STATES not found")
    states = m.group(1).split()

    master = (REPO / "replication" / "run_machineA.do").read_text(encoding="utf-8")
    m = re.search(r"^foreach s in ([a-z ]+) \{\s*\n\s*local inputs .*merged_data\.dta", master, re.M)
    if not m:
        sys.exit("run_machineA.do: model-output state list not found")
    codes = m.group(1).split()

    snu_ft = f"{SNU}/fixing_transcription_errors/DATA"
    snu_ed = f"{SNU}/enum_date/DATA"
    f_ft = f"{F}/fixing_transcription_errors/DATA"
    f_ed = f"{F}/enum_date/DATA"
    model = f"{snu_ft}/TRANSCRIPTIONS/USCensus1940FullCount/output_and_output1_ssha2025"

    # The link files the paper uses: config.do's REP_LINKS "v26" block (2026-12-16).
    blk = re.search(r"""if `"\$REP_LINKS"' == "v26" \{(.*?)\}""", config, re.S)
    if not blk:
        sys.exit("config.do: REP_LINKS v26 block not found")
    tag = dict(re.findall(r'global (REP_LINK_\w+)\s+"([^"]+)"', blk.group(1)))
    need = ("REP_LINK_OLD", "REP_LINK_NEW", "REP_LINK_FS12", "REP_LINK_FS30", "REP_LINK_FS40")
    if sorted(tag) != sorted(need):
        sys.exit(f"config.do: v26 block sets {sorted(tag)}, need {sorted(need)}")

    def link(k):
        return f"{snu_ed}/INTERMEDIATE/link1930_1940_{tag[k]}_noraceblock0.dta"

    files = [
        f"{snu_ft}/ORIGINAL/census1940_all_labeled_data.dta",
        link("REP_LINK_OLD"),
        link("REP_LINK_NEW"),
        f"{f_ed}/ORIGINAL/all_states_socio_demo_char_for_SSHA2025.dta",
    ]
    files += [f"{f_ft}/INTERMEDIATE/merged_{s}1940.dta" for s in states]
    files += [f"{model}/{c}/merged_data.dta" for c in codes]
    # Sec 4.3 (MATCHING/fs_avg_performance.do, fs_cells.do).
    files += [link(k) for k in ("REP_LINK_FS12", "REP_LINK_FS30", "REP_LINK_FS40")]
    for y in (1930, 1940):
        # v26 (config.do REP_LINKS): Ancestry initials from the v26 divided files.
        d = Path(f"{f_ed}/INTERMEDIATE/divided_file{y}_v26_ans_cleaned")
        div = sorted(p.as_posix() for p in d.glob("norace*.dta"))
        if not div:
            sys.exit(f"no norace*.dta under {d}")
        files += div
    # Tables 5-6 ABE columns (MATCHING/score_v26_links.do, 2026-12-16): its sample,
    # truth, the pre-v26 pair and v26 New it checks against, and its initials.
    files += [f"{snu_ft}/INTERMEDIATE/linkage_sample1940.dta",
              f"{f_ft}/INTERMEDIATE/mlp_training1930_1940.dta"]
    files += [f"{snu_ed}/INTERMEDIATE/link1930_1940_{t}_noraceblock0.dta"
              for t in ("ans_cleaned", "true_cleaned", "v26_ml1940_cleaned")]
    for dname in ("divided_file1940_v26_true_cleaned", "divided_file1940_v26_tgt_cleaned",
                  "divided_file1930_ans_cleaned"):
        d = Path(f"{f_ed}/INTERMEDIATE/{dname}")
        div = sorted(p.as_posix() for p in d.glob("norace*.dta"))
        if not div:
            sys.exit(f"no norace*.dta under {d}")
        files += div
    # Profile names (MATCHING/profile_names_score.do, profile_names_jw.do), 2026-11-16.
    files.append(f"{f_ft}/INTERMEDIATE/profile_names/profile_names.dta")
    # Written by create_figures_SSHA2025.do; hashed so a -SkipRebuild run can
    # be tied to the analysis file it used.
    files.append(f"{snu_ed}/INTERMEDIATE/temp.dta")
    if len(states) != 50 or len(codes) != 49:
        sys.exit(f"expected 50 state files and 49 model folders, found {len(states)} and {len(codes)}")
    return files


NOTE = 'Every row but the last is a frozen input: the 103 read since 2026-11-03, plus, since 2026-11-10, the three FamilySearch-name link files and the Ancestry divided files read by the Sec 4.3 scripts, and, since 2026-11-16, `profile_names.dta`, read by the profile-name scripts behind the slide on agreement with FamilySearch profiles, and, since 2026-12-16, the v26 link files (config.do `REP_LINKS`) and the inputs of `MATCHING/score_v26_links.do` (the ABE columns of Tables 5-6): its sample, truth file, comparison link files and divided files. The last, `temp.dta`, is the analysis file: a full run writes it (`create_figures_SSHA2025.do`) and a `-SkipRebuild` run reads it, so its hash identifies the analysis file as of this manifest, not a full-run input. Code inputs (e.g. `CODE/label_socio_demo.do`) are versioned by git, not hashed here.'


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 23), b""):
            h.update(chunk)
    return h.hexdigest()


def short(path):
    return path.replace(SNU, "$REP_SNU").replace(F + "/", "$REP_F/")


def read_manifest():
    rows = {}
    for line in MANIFEST.read_text(encoding="utf-8").splitlines():
        m = re.match(r"\| `([^`]+)` \| [\d,]+ \| [\d-]+ \| `([0-9a-f]{64})` \|", line)
        if m:
            rows[m.group(1)] = m.group(2)
    return rows


def main():
    if socket.gethostname().upper() != "ARTS-ECON-CM":
        sys.exit("this manifest describes machine A's inputs; run it on ARTS-ECON-CM")
    check = "--check" in sys.argv[1:]
    files = input_list()
    missing = [f for f in files if not os.path.exists(f)]
    if missing:
        sys.exit("missing inputs:\n  " + "\n  ".join(missing))
    old = read_manifest() if check else {}

    rows, changed, t0 = [], [], time.time()
    total = sum(os.path.getsize(f) for f in files)
    done = 0
    for i, f in enumerate(files, 1):
        size = os.path.getsize(f)
        digest = sha256(f)
        done += size
        mtime = time.strftime("%Y-%m-%d", time.localtime(os.path.getmtime(f)))
        rows.append(f"| `{short(f)}` | {size:,} | {mtime} | `{digest}` |")
        if check and old.get(short(f)) != digest:
            changed.append(short(f))
        print(f"[{i}/{len(files)}] {done / total:6.1%}  {short(f)}", flush=True)

    if check:
        print(f"\n{len(files) - len(changed)} unchanged, {len(changed)} changed or new")
        for c in changed:
            print("  CHANGED:", c)
        # A divided-file shard deleted from disk drops out of the glob, so it is
        # not "missing" above; it shows up only as a manifest row with no file.
        gone = sorted(set(old) - {short(f) for f in files})
        for g in gone:
            print("  GONE (in the manifest, not on disk):", g)
        sys.exit(1 if changed or gone else 0)

    header = [
        "# Input manifest (machine A)",
        "",
        "Generated by `replication/hash_inputs.py`; do not edit by hand.",
        f"Written {time.strftime('%Y-%m-%d %H:%M')} on {socket.gethostname()}, "
        f"{len(files)} files, {total / 1e9:,.1f} GB, {(time.time() - t0) / 60:.0f} min.",
        "Paths use `config.do`'s roots. Check with `python replication/hash_inputs.py --check`.",
        "",
        NOTE,
        "",
        "| File | Bytes | Modified | SHA-256 |",
        "|---|---|---|---|",
    ]
    MANIFEST.write_text("\n".join(header + rows) + "\n", encoding="utf-8")
    print(f"wrote {MANIFEST}")


if __name__ == "__main__":
    main()
