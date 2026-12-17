# SG-EXP-U48-01 summary

This lane ran under the name its brief suggested, so its work is in the lane folder `EXP-U48-01-FABLE/`: SUMMARY.md, PLAN.md, PR/, proof-for-publish/, raw/ and the council answers. Its STATUS there reads `done`.

- Queued: `JUDGE-QUEUE/items/EXP-U48-01-FABLE.json`, a new PR on fwupd/fwupd titled "qubes: Require a PKCS#7 signature on downloaded metadata [sec:low]" (head b28e27ba2, tree 86a283b09908f7bc378507ed5e8f15f6cacb5c84).
- Council: EXP-U48-01-FABLE rounds 1 to 3 on the code, the last one a shape review that said ship for that tree, and EXP-U48-01-FABLE-PR rounds 1 and 2 on the PR text. The last rounds are clean.
- The held issue draft EXP-U3-ver-fwupd-jcat-issue stays held for good; the PR carries the explanation.
- Lab: perf3bm was left stock (`rpm -V fwupd-qubes-dom0` clean, `updatevm` at its default, no throwaway qube, LOCK free). No other lab was used.
- Models: Claude Opus 5.5 wrote the patch, the tests, the texts and the proof page and ran the tests; GPT 6.3 Astra reviewed them; Gemini 4 Neon had verified the finding. The per-step table is in `EXP-U48-01-FABLE/SUMMARY.md`.

## Hold fix 1 (17 Dec)
Answered in /srv/qubes-lab/runs/completion-20261212/EXP-U48-01-FABLE/SUMMARY.md (section Hold fix 1); queue item updated in place.
