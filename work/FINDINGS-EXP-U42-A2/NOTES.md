skills loaded: qubes-description-quality (with references/security-writing.md), clear-human-communication, qubes-code-quality, qubes-submission-council (plus rules PROOF-RULES.md and CLARITY-RULES.md) 2026-12-16T06:27:57Z (lane FINDINGS-EXP-U42-A2 on aws2; this session runs on anthropic/claude-opus-5-5)

# Notes: FINDINGS-EXP-U42-A2 (16 Dec 2026)

## Start

- Lane FINDINGS-EXP-U42 ran on lanes4, which has been unreachable since about 19:59 UTC on 15 Dec. On aws it left only NOTES.md (skills lines), STATUS (moved to this lane), `tmp-apply/` (its docs.patch of 15 Dec 17:02 UTC and a publisher replay) and nine council rounds in `COUNCIL/FINDINGS-EXP-U42/`. No PLAN.md or SUMMARY.md and no queue item of its own; the round-9 critiques were never answered.
- Copied what this lane builds on into `built-on/`: the old docs.patch, round 9 of its council, round 8's RESPONSES.md.
- Tracker clone on aws2 at `f5f888edd5395f5700af53150fa20a4194c5ffdf` (2026-12-16T06:31:12Z, BASE.txt). The old docs.patch applied cleanly: 128 new files, 3 modified parent READMEs.

## Duplicate and state checks (06:30 UTC)

- JUDGE-QUEUE `items/`, `claimed/`, `held/`, `done/`: no item mentions EXP-U42; FINDINGS-EXP-U42 queued nothing. `EXP-U3-ver-xen-efi-install-pr` (the kernel-install PR) is still held (held note of 12 Dec).
- `docs/submissions.md` (last change 2026-12-16 04:57 UTC): only the OEMDRV and L-01 items match (qubes-issues#11406, qubes-anaconda#43, qubes-issues#11407, qubes-core-admin-linux#255).
- GitHub snapshot `taken_at` 2026-12-16T06:16:18Z: all four are OPEN.
- qubes-issues#8206 is "Sign boot images" (EXP-U42 `finding-02/report.md`); the anonymous API was rate-limited, so the title comes from the finder's report.

## Edits (anthropic/claude-opus-5-5)

- Round 9 of the old item: every point answered in `round-9-RESPONSES.md`; the blocking point (finding 4 row) fixed.
- `qubes-issues#8206` is a link again: `check_index.py` now exempts proofs, audit notes and advisories from the inventory (`inventory_numbers()`); with the links and the files marked intent-to-add, `check_index.py` PASS and `test_index.py` 10 passed.
- Findings table: verdict column now says where each finding went.
- Claims re-checked against the raw logs for every changed sentence: `wave4c-13.log` line 269 (`RESULT TIMEOUT after 242s`, no emergency-mode line, no 13d serial log); `wave6-v3.sh` lines 321-329 and 334; `bare-metal-esp-readers.txt` line 22 (`ExecStart=bootctl --no-variables --graceful update`); parent dracut README table (control, before, after) against `uefi-nvme-rerun/logs/wave4a.log` sections 07-09; `bare-metal-esp-stub.log` line 1 (KSM off); `source-check.log` G1 (SUBLEVEL = 68) and the ten pinned commits; `offline-inventory.txt` lines 14-19 and `05-bootchain-extra.txt` lines 3-5.
- Scrub check of all 131 files: no lab host, IP address, instance ID or lane name; the only pattern hits are older text in the parent READMEs (EXP-U9 marker strings, a `format-matrix` log name) and the prescribed audit file name.

## Checks

- style-check `--kind issue`: 0 FAIL on all 13 new pages; the 3 parent pages have the same FAIL and WARN lists at the base (older text).
- render_md.py `--check`: 0 errors and 0 warnings on the 13 new pages; the parent pages have the same findings at the base. Looked at: the audit page (desktop and phone, top), the GRUB entry page with its screenshots.
- Publisher replay (`apply-test.sh`, fresh clone): with the final docs.patch at the base and at tracker HEAD `135db2a497d959ad5d386cb022ae6d722ccfc8f8` (07:11 UTC), clean apply, 131 staged, 9 PNG as LFS pointers (8 objects; the two Secure Boot refusal captures are identical), CHECK_INDEX_OK, TEST_INDEX_OK, SECRET_SCAN_OK.
- Final state: 0 FAIL from style-check and 0 render errors on all 13 new pages; Markdown diff 16 files, 1,194 insertions, 1 deletion.

## Council

- FINDINGS-EXP-U42-A2 round 1 (prose, one combined file `docs-prose.md`): `openai/gpt-6.3-astra` cut pass, 21 deletions (20 kept, 1 restored in merged form); reader restated the lead; RESULT clean.
- Round 2 (`docs-prose-r2.md`): 20 edits (11 taken, 5 with a change, 4 not taken); RESULT clean.
- Round 3, the last (`docs-prose-r3.md`): 41 edits (33 taken, 6 with a change, 2 not taken); RESULT clean. After it only its edits were applied, plus one trailing space removed and one noun put back in edit 3.
- Every cut and reader point is answered in `round-N/RESPONSES.md` under `/srv/lanes/council/FINDINGS-EXP-U42-A2/` and `COUNCIL/FINDINGS-EXP-U42-A2/` on the lab host.
