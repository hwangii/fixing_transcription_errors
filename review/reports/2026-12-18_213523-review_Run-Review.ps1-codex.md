# Codex review

*Rendered 2026-12-18 21:40. Source: `F:\github_repos\fixing_transcription_errors\review\reports\2026-12-18_213523-review_Run-Review.ps1-codex.json`*

**Dimensions:** correctness

**Result:** 1 major, 2 minor

## Summary

The runner can publish an interrupted reviewer run as a successful report; an existing Antigravity report shows this occurred. The most important fix is to require a successful reviewer status and a valid verdict before reporting success. Two smaller path and scope issues can also cause a review to cover the wrong material.

## Triage

| # | Sev | Conf | Finding | Location | Disposition |
|---|-----|------|---------|----------|-------------|
| 1 | MAJOR | verified | An interrupted reviewer run can be published as a successful report | `review/Run-Review.ps1:358-365, review/Run-Review.ps1:453-482` | **Accepted risk, pre-existing** (not in this change): rendering a report despite a nonzero exit is long-standing deliberate behaviour; agy status check worth a separate change. Raised with the author. |
| 2 | minor | verified | Default dimensions are hardcoded instead of read from the selected scope file | `review/Run-Review.ps1:161-169, review/Run-Review.ps1:219-232` | **Accepted risk, pre-existing:** the checked-in SCOPE.md lists all four dimensions, so the hardcoded default matches it today. |
| 3 | minor | verified | A relative paper path can point to a different file for the reviewer | `review/Run-Review.ps1:210-216, review/Run-Review.ps1:299-302` | **Accepted risk, pre-existing:** -PaperPath is passed as an absolute path in practice. |

> Fill the Disposition column: **Fixed** (with commit) / **Rebutted** (with reason) / **Accepted risk** (with why).

## Findings

### 1. An interrupted reviewer run can be published as a successful report

`failed-reviewer-run-counted-as-success` · **MAJOR** · correctness · confidence: **verified** (traced in source)

**Where:** `review/Run-Review.ps1:358-365, review/Run-Review.ps1:453-482`

**What the code does**  
The Codex branch warns when `$rc -ne 0` but still renders and returns `$true` if the output file is nonempty. The Antigravity branch extracts any nonempty `structured_output` and returns `$true` without checking `$rc` or the envelope's `status`. Both branches ignore whether `Render-Report` succeeded. The existing `2026-11-13_184451-working-agy.raw.json` has `status: ERROR` and `finished_reason: error`, yet a matching Markdown report exists.

**Why it matters**  
An interrupted or incomplete review can be treated as finished, so a missing finding about a paper result may go unnoticed.

**How to check**  
Parse `review/reports/2026-11-13_184451-working-agy.raw.json` from its first `{` and print `status`, `finished_reason`, and whether `structured_output` exists; then check for the matching `.md` report.

**Suggested fix**  
Require a zero process exit code and an Antigravity `SUCCESS` status before accepting output. Validate the verdict and make rendering failure propagate as `$false` to dispatch.

---

### 2. Default dimensions are hardcoded instead of read from the selected scope file

`scope-default-ignores-scope-file` · **minor** · correctness · confidence: **verified** (traced in source)

**Where:** `review/Run-Review.ps1:161-169, review/Run-Review.ps1:219-232`

**What the code does**  
When `-Scope` is omitted, `$Scope = $AllDims` always selects four fixed dimensions. The script does not read the active-dimensions table in `$ScopeRef`, although the prompt describes that file as defining this project's scope.

**Why it matters**  
A scope file that activates fewer dimensions will still produce a prompt requesting all four, making the reported review coverage inconsistent with the selected project scope. The current checked-in scope happens to list all four.

**How to check**  
Use a temporary `-ScopeFile` whose active table lists only `correctness`, omit `-Scope`, and inspect the generated `*-prompt.md`; it will list all four dimensions.

**Suggested fix**  
Parse and validate active dimension keys from `$ScopeRef`, then use those keys as the default and as the allowed set for explicit `-Scope` values.

---

### 3. A relative paper path can point to a different file for the reviewer

`relative-paper-path-resolved-in-different-directory` · **minor** · correctness · confidence: **verified** (traced in source)

**Where:** `review/Run-Review.ps1:210-216, review/Run-Review.ps1:299-302`

**What the code does**  
`Test-Path $PaperPath` checks a relative path from the caller's current directory, but the unchanged `$PaperPath` is put in the prompt while Codex is launched with `--cd $RepoRoot`. The reviewer therefore resolves the relative path from the repository root.

**Why it matters**  
When the script is launched from another directory, claims may be checked against the wrong draft or no draft even though the preflight found the intended file.

**How to check**  
From outside the repository, compare `Resolve-Path draft.tex` in the caller's directory with `Resolve-Path draft.tex` after `Set-Location` to the repository root; the prompt retains only `draft.tex`.

**Suggested fix**  
After `Test-Path`, replace `$PaperPath` with `(Resolve-Path $PaperPath).Path` before constructing the prompt.

---

## Checked and sound

- **Working-tree targeting includes untracked files.** — The prompt calls out `??` files at review/Run-Review.ps1:173, and the empty-change preflight adds `git ls-files --others --exclude-standard` at review/Run-Review.ps1:199-201.
- **An external root is checked and resolved before use.** — Existence and absolute-path resolution are at review/Run-Review.ps1:69-74.
- **The same saved prompt is supplied to both reviewer branches.** — The prompt is written at review/Run-Review.ps1:267-270; Codex receives `$prompt` at line 345 and Antigravity receives a pointer to `$promptFile` at lines 389-391.
- **Antigravity extracts the structured verdict rather than its free-text response.** — The extraction uses `env.get('structured_output')` at review/Run-Review.ps1:461-473.

## What this review could not establish

- No paper draft was supplied, so manuscript claims could not be checked.
- The reviewer CLIs and Stata pipeline were not run during this read-only review; live exit-code behavior was inferred from source and the checked-in Antigravity envelope.
- External census data were not read, so no scientific result was recomputed.
