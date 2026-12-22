# Xen audit snapshot refresh

`docs/audits/xen-per-file-2026-12.md` is the only changed file.
The patch uses the later 22 December collector snapshot, links the
companion notes and test pages, and records the MSI duplicate. It
contains no new lab instructions or exploit material. This lane did
not commit, publish, post, send mail, or run new Xen tests.

## Checked facts

- `XENWAVE-COVERAGE-20261222T1735Z/coverage.json` and `coverage.md`
  agree on 1,226 source verdicts, 113 `needs-lab` verdicts (106
  cross-family), 7 retained variants, 0 pending second passes and 0
  collector problems. Of 1,419 spot checks, 1,411 agree. The corrected
  `XV-015S/SPOTCHECK.tsv` row has `clean` in both verdict columns.
  `XV-R07/VERIFY.md` now marks the courtesy reference as a note. The
  patch replaces the stale exclusion fold.
- The 69 findings comprise 55 `needs-lab` reproductions, 3
  reproductions under other verdicts, and 11 source confirmations.
  The `needs-lab` row also records 28 blocked, 3 not reproduced and
  27 pending. Other verdicts account for 2 more blocked lab results.
  The 27 pending records have 12 distinct retry assignments. The
  collector does not record the assigned model, so the page does not
  name one. The findings count is not a count of vulnerabilities.
- The `docs/submissions.md` index at the base, the GitHub snapshot
  taken at `2026-12-22T17:43:51Z`, the judge queue and tracker
  retraction paths supplied the publication cross-check. The
  `XEN-X0020-mail.md` receipt in `done/` and the `XEN-X0075-mail.json`
  item still in `items/` support the sent and queued states. The B10
  through B12 triage `STATUS` files record routing, with no separate
  review receipt found. The page does not equate triage with approval
  to send a report.
- The Xen list archive and `XEN-DEVEL-N4-MAIL-SOL/SUMMARY.md` agree
  that Stefano Stabellini's 15 December 2026 patch already covers the
  MSI path. The duplicate was retired. The patch does not cover HPET;
  the test page describes HPET as source inspection only.

| Link in the tracker | Revision verified on `origin/main` |
| --- | --- |
| Xen audit notes and `#tracker-corrections` | `fefe942f947b0816a21d745afbc4e98fb6c85cbd` |
| HVM save and restore | `e90f60344971f3323b665643182490cb6e446593` |
| x86 instruction emulation | `c26955c67a70131c8511afb863c38064e5a377dc` |
| AMD IOMMU interrupt remapping, console timestamps, MSI-X read-only range, and HVM cache attributes | `a91df2bc632c8f91e5e4465d0b8583517fbd8659` |
| Concurrent HypFS reads and vchan socket proxy | `78b970f8f2afc5d11e8ecf470ad26138a6f88ca8` |

The working lab mirror supplied the GitHub commit evidence; no
authenticated GitHub lookup was used. The public Xen archive supplied
the upstream patch date, author and scope. The companion pages do not
enumerate the collector findings, and the update makes no new claim
about a shipped Qubes OS release.

## Verification

- `BASE.txt` pins `106a24a59e4da0f716c44a8d44029679bc8cb07c`.
  The ordinary clone failed because the lab checkout lacked promised
  objects. A lane-owned sparse checkout used the pinned commit and
  tree objects and the exact Markdown blobs; the tracker was read only.
- `render_md.py` generated the before and after sets in `renders/`.
  Inspected both themes at 1280 px and 390 px, plus the expanded
  desktop folds. `render_md.py --check`: 0 errors, 0 warnings.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`:
  0 failures, 1 warning. `models-line` is unchanged: the per-step
  model list stays in the audit's provenance fold because this page
  is itself an audit record, not a GitHub issue body.
- `git diff --check` and `git apply --check --whitespace=error`
  passed. The patch passed the forward check against the sparse
  base index and the read-only lab checkout, and the reverse check
  against the edited file. A count and link check matched the final
  draft to the collector values and companion inventory.

Patch SHA-256: `8ad05e699470ce4c8c19786c1d9b6756262fe8c9765b52cb91e6c4e7d8dc9fb9`.

## Council and models

Round 1 initially hit the launcher deadline. The completed retry was
reviewed by `ai-gateway/gemini/gemini-4-neon` and raised five blocking
points. `COUNCIL/DOCS-XEN-WAVE-C7-UPDATE-SOL/round-1/RESPONSES.md`
records how the draft addresses those points and the four suggestions.
Round 2 was clean with no cuts. Its reader noted that "verdicts" could
refer to the function tables. The final draft says "lead verdicts"
and calls the 69 items findings-index entries. The other reader
points are answered in `round-2/RESPONSES.md`. Round 3 received the
revised patch with three before/after screenshots. It returned
`RESULT: clean (0 open reader points)` and made no cuts. The reviewed
artifact matches the handoff patch byte for byte. The final reader
points are answered in `round-3/RESPONSES.md`; no text changed after
that check.

| Step | Model |
| --- | --- |
| Source checks, prose, rendering, link, style and patch verification | `openai/gpt-6.2-sol` |
| Plan critique and both prose reviews | `ai-gateway/gemini/gemini-4-neon` |

Skills loaded: clear-human-communication, qubes-code-quality,
qubes-description-quality, qubes-submission-council, git and visual-qa,
2026-12-22 UTC. No code-quality guide for this tracker was installed.
There were no code changes or new lab results.
