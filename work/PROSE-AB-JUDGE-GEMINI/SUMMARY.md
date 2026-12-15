# PROSE-AB-JUDGE-GEMINI Summary

Evaluated all 7 blind A/B pairs present in `/srv/qubes-lab/runs/completion-20261212/PROSE-AB-20261214/blind/` against their source fact files listed in each item's `FACTS.md`, `/srv/qubes-lab/tracker` (read-only URL verification), `WRITER-BRIEF.md`, `qubes-description-quality` (including D0 linguistic checks and D6 word count), and `clear-human-communication`. Item 4 from `WRITER-BRIEF.md` (`issue-template-manager`) was not present in `blind/`.

## Per-item winners and overall count

| Item | Winner | Errors (A / B) | Rule breaks (A / B) | Visible words (A / B) |
|---|---|---|---|---|
| `comment-11352` | B | 0 / 0 | 0 / 0 | 80 / 80 |
| `comment-11414` | A | 0 / 0 | 0 / 0 | 83 / 77 |
| `mail-jan-beulich` | B | 0 / 0 | 0 / 0 | 192 / 174 |
| `pr-core-admin-expire-resume` | B | 0 / 0 | 1 / 0 | 249 / 251 |
| `pr-doc-connecttcp` | A | 0 / 0 | 0 / 1 | 242 / 248 |
| `pr-openqa-artifacts` | A | 0 / 1 | 0 / 0 | 247 / 250 |
| `reply-1006-ben` | B | 0 / 0 | 0 / 0 | 58 / 66 |

Overall: **A: 3, B: 4, tie: 0** (7 items judged; `issue-template-manager` absent from `blind/`).

## Key findings

- **Accuracy:** One factual error across all 14 texts: in `pr-openqa-artifacts`, B fabricated a mutable `blob/main/` proof link (`proofs/QubesOS__openqa-tests-qubesos__safe-repo-artifact-unpack/README.md`) that does not exist in `/srv/qubes-lab/tracker`, whereas A used `<PROOF_URL>` because the proof was unpublished. All other numbers, versions, package names, and tracker permalinks checked out against their sources.
- **Hard rules:** Two incomplete security-grounds paragraphs in the first lines of `sec` PRs: `pr-core-admin-expire-resume` A omitted what was shown from its security grounds, and `pr-doc-connecttcp` B deferred it to `"Shown below on Qubes OS 4.3.2."` while leaving the qrexec boundary implicit. All 14 texts carried the required AI disclosure and valid `[sec:low]` tags where applicable, with no leaked lab host names, AWS/workstation IPs, or internal lane IDs.
- **Maintainer usefulness and D0 language:** The deciding factors on error-free pairs were giving the maintainer the exact decision context upfront (honest `"No"` + `default_dispvm` rationale in `comment-11414` A; injected-failure scope + `qvm-start` boundary in `comment-11352` B; specific index-vs-scaling design question + Qubes audit context in `mail-jan-beulich` B; 3-arm table + `#999` distinction + full regression fold in `pr-core-admin-expire-resume` B; explicit `Examples 1 and 2` + complete security grounds in `pr-doc-connecttcp` A; reservation-expiry rationale + new bare-metal runs in `reply-1006-ben` B) and avoiding W7 dangling pronouns (`Both rules`, `Both endpoints`, `There ... this lets it`), S6 semicolon run-ons, and S1 centre-embedding.

## Constraints and attribution

- Strictly read-only with respect to upstream repos, tracker, blind inputs, GitHub, mail, and Matrix; no subagents started; no writer directories or unblinding keys accessed.
- Deliverables written to `/srv/qubes-lab/runs/completion-20261212/PROSE-AB-JUDGE-GEMINI/` on `aws`: `VERDICTS.md`, `verdicts.json`, `SUMMARY.md`, `STATUS`.
- Judge model: `gemini/gemini-4-neon`.
