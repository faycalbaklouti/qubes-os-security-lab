VERDICT: accept

Third independent offline review of the Xen per-file wave setup, scoped to round 2's blocking calibration-blindness finding, answers-file isolation, the four non-blocking items, and full prompt generation from the current `chunks.tsv`.

All checks passed with zero blocking defects. The setup tools, status base, templates, and prompt generator are ready for the calibration and wave runs.

Hosts used (read-only on all setup, status, and orchestrator files):
- aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): full reads of `xenwave_prompts.py`, templates, `REMOTE-LANE-HEADER.md`, `samples/*.prompt.md`, `README.md`, `SUMMARY.md`, `CHANGES.md`, `NOTES.md`, `index/sanity.txt`, `scope.tsv`, `chunks.tsv`, and `/srv/lanes/xenwave-status/`; filesystem and content checks for `xenwave-calib-answers.md`; bad-argument CLI checks; scratch generation of all 497 finder prompts plus verifier/lab prompts.
- aws (`<cloud-host>`, boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): round 2 `REVIEW.md` read and live `wave_status.py --remote aws --base /srv/lanes/xenwave-status` run.

---

## Blocking items (0)

None.

---

## Check 1: Calibration blindness (`samples/XFC-0001.prompt.md`, `XFC-0002.prompt.md`, `XFC-0003.prompt.md`)

Read all three sample prompts in full (lines 1-107, including `REMOTE-LANE-HEADER.md` and the complete filled body), audited every occurrence of sensitive paths and keywords across both the bodies and `REMOTE-LANE-HEADER.md`, and confirmed all three are byte-for-byte identical to fresh output of `xenwave_prompts.py`.

1. **No instruction sends the finder to any forbidden path or tool:**
   - **Other tree (`r43`):** stripped from `INPUTS` and `METHOD 5`. Mentioned only in `CALIBRATION CHUNK` (`opening the r44 or r43 copy of this same file` is forbidden; a scoring lane does cross-tree comparison).
   - **This file's copy in either tree (`trees/r44` or `trees/r43`):** `INPUTS` restricts `/srv/lanes/xenwave/trees/r44` to `only for callers and callees in other files`; `CALIBRATION CHUNK` explicitly forbids `opening the r44 or r43 copy of this same file` and `diffing this file against anything`.
   - **`/srv/qubes-lab/repos/xen`:** stripped from `INPUTS` and `METHOD 5`; `CALIBRATION CHUNK` explicitly forbids `opening this file's current version or its history in /srv/qubes-lab/repos/xen or in any other clone`. (`REMOTE-LANE-HEADER.md` bullet 5 only inventories host directories on `aws` without instructing the finder to open them.)
   - **`xsa-history.tsv`:** stripped from `INPUTS`, `METHOD 4` (step `l.` removed), and `METHOD 5`; explicitly forbidden in `CALIBRATION CHUNK`.
   - **`xenidx.py similar` on this file:** stripped from `METHOD 5`; `INPUTS` explicitly limits `xenidx.py` to `only query and callers: the index does not hold this copy`, and `METHOD 2` calls only `xenidx.py callers`.
   - **Other lanes' directories or transcripts:** explicitly forbidden in `CALIBRATION CHUNK` (`reading another lane's directory or transcript (under /srv/lanes/ on aws2 or the runs directory on aws), or any file under /root`). `DELIVERABLE` requests only `from your own transcript` (written to `/srv/lanes/<LANE>/out.jsonl`, outside `/root`), and `REMOTE-LANE-HEADER.md`'s verifier-independence check applies only `"before treating a verifier as independent"`, not to finders.
   - **`/root`:** explicitly forbidden in `CALIBRATION CHUNK`. `REMOTE-LANE-HEADER.md` notes `/root/.omo/agent/AGENTS.md` is already in context, and `/root/e2e/LOCK` applies only to bare-metal dom0 package swaps.
   - Checked `scope.tsv` for all three calibration paths (`xen/arch/x86/irq.c`, `xen/common/event_channel.c`, `xen/arch/x86/hvm/viridian/viridian.c`): all three have `-` in `qubes patches touching it` and reference only earlier audit lanes (none from `XEN-WAVE-SETUP-20261219`), while `CALIBRATION CHUNK` forbids opening other lanes' directories.

2. **Prohibition holds for the whole session, including after a lead:**
   - `CALIBRATION CHUNK` explicitly states: `For the whole session, also after you have written a lead, these are not allowed:` followed by all five prohibitions, and adds `A scoring lane does the duplicate search, the comparison with other trees and the variant search for this chunk.` The round 2 clause allowing `repos/xen` duplicate checks after a lead has been removed.

3. **No step of `METHOD` contradicts `CALIBRATION CHUNK`:**
   - Steps 1-3 read the `calib/<n>/` file in source order, write `LEDGER.tsv` using `xenidx.py callers` and grep, and keep going after a lead.
   - Step 4 lists bug classes `a.` through `k.` only (`l.` XSA history is gone).
   - Step 5 lists the five lead fields only (path, attacker control and defect, Qubes preconditions, decisive observation, confidence); duplicate search, `r43` comparison, and `xenidx.py similar` variants are gone.
   - Step 6 runs `ledger_check.py` on `LEDGER.tsv` (confirmed `calib/C-0001..0003.tsv` match `chunks/C-0001..0003.tsv`).

Cosmetic note (non-blocking): stripping the last bullet of `INPUTS` and step `l.` of `METHOD 4` leaves the preceding lines (`xenidx.py` in `INPUTS` and `k.` in `METHOD 4`) ending with `;` rather than `.`.

---

## Check 2: Calibration answers file (`xenwave-calib-answers.md`)

- **No copy under `/root`, `/srv`, or `/tmp` on aws2:**
  - Direct checks (`exists`/`lexists`) on `/root/xenwave-calib-answers.md`, `/srv/xenwave-calib-answers.md`, `/tmp/xenwave-calib-answers.md`, `/srv/lanes/xenwave/{,calib/}xenwave-calib-answers.md`, and `/srv/lanes/xenwave/orchestrator/XFC-SCORE-20261220.prompt.md` all returned `False`.
  - Full `ls -la /root`, full `find /root` and `find /tmp`, full `find /srv/lanes/xenwave` (pruning `trees`, `venv`, `model`) and `/srv/lanes/xenwave-status`, `find /srv -maxdepth 3`, per-directory scans of every `/srv/*` subtree (pruning `.git`, `trees`, `venv`, `model`, `node_modules`, `__pycache__`, `target`, `work`), and `find /srv/lanes/XEN-WAVE-SETUP-20261219 -maxdepth 3` all returned zero hits for `xenwave-calib-answers.md`, `*calib*answer*`, or `*XFC-SCORE*`.
- **No content in `/srv/lanes/xenwave/` or its subfolders:**
  - `XFC-SCORE-20261220.prompt.md` has been removed from `/srv/lanes/xenwave/orchestrator/`.
  - Content searches across `/srv/lanes/xenwave/` (excluding `trees`, `venv`, `model`, `index`) found only `SUMMARY.md:40` naming the old path `` `aws2:/root/xenwave-calib-answers.md` `` (acceptable since the file is gone) and general setup/blindness notes in `NOTES.md:14` and `SUMMARY.md:55` with no seeded XSA numbers, commits, or answers.
  - `calib/` holds only the three unchanged Dec 19 source copies (`irq.c` 88,152 B, `event_channel.c` 45,408 B, `viridian.c` 33,590 B), `C-0001..C-0003.tsv`, and `chunks-calib.tsv`.

---

## Check 3: Round 2 non-blocking items (#1-#4)

1. **D0 template checklist link — fixed:** `XEN-FINDER-D0.template.md:10` now points to `items a to l of METHOD step 4 in /srv/lanes/xenwave/orchestrator/XEN-FINDER.template.md`. Verified that file exists (`0444`) and its `METHOD` step 4 has all 12 items `a.` through `l.`.
2. **Status base `/srv/lanes/xenwave-status/` and `wave_status.py --base` — fixed:**
   - `/srv/lanes/xenwave-status/chunks.tsv` has 497 data rows (same header as `/srv/lanes/xenwave/chunks.tsv`, 0 added rows, and exactly the 11 `DATA_ONLY` rows from `xenwave_prompts.py` removed: `X44-0376..X44-0384`, `X44-0347`, `X43-0113`).
   - `/srv/lanes/xenwave-status/chunks` symlinks to `/srv/lanes/xenwave/chunks`; verified `ledger_check.py --base /srv/lanes/xenwave-status` resolves chunk function lists cleanly (`C-0001..C-0003`, `X44-0025`).
   - Ran `/srv/lanes/xenwave/venv/bin/python /srv/lanes/xenwave/wave_status.py --remote aws --base /srv/lanes/xenwave-status --state <scratch>` against `/srv/qubes-lab/runs/completion-20261212` on `aws`: exited `0` with empty stdout/stderr (0 finder lanes exist on `aws` yet) and cleaned up the scratch state file.
   - Confirmed `wave_status.chunk_ids('/srv/lanes/xenwave-status') == 497`, and verified in-memory `wave_status.update()` against `/srv/lanes/xenwave-status` emits `XW-PROGRESS finished=25/497 ...` and `XW-PROGRESS finished=497/497 ...` (`final_done=True`) while ignoring a `DATA_ONLY` lane directory (`XF44-0376`).
3. **`index/sanity.txt` — noted:** Lines 101-108 still show the Dec 19 pre-fix `similar` output (`gnttab_copy` at rank 1 without `gnttab_copy_one`); left unchanged as permitted.
4. **Verifier template and CLI bad-argument handling — fixed:**
   - `XEN-VERIFIER.template.md:4` now explicitly lists `CLASS.md (D0 and BOOT chunks)` and `CASES.tsv, TABLE.tsv or MACROS.tsv (special chunks)`, matching every file named by `SPECIAL_NOTES` (`X44-0078` -> `CASES.tsv`, `X44-0025` -> `TABLE.tsv`, `X43-0009` -> `MACROS.tsv`).
   - Tested `xenwave_prompts.py` on 12 invalid argument forms (no args, `bogus`, `finders` with no path, `finders <tsv> --bogus`, `finders <tsv> --bogus X44-0001`, `finders <tsv> --ids`, `finders <tsv> --ids ""`, `finders <tsv> --ids X44-0001 extra`, and wrong arity for `verifier` and `lab`): all 12 exited `rc=1` with empty stdout and the full usage docstring on stderr. Unknown `--ids X44-9999` also exited `rc=1` with `unknown chunk ids: ['X44-9999']`.

---

## Check 4: Full prompt generation from current `chunks.tsv`

Copied `xenwave_prompts.py`, `REMOTE-LANE-HEADER.md`, and all four templates into a scratch directory under this lane dir (`tmp/gen-check/`), ran `python3 -B xenwave_prompts.py finders /srv/lanes/xenwave/chunks.tsv`, plus `verifier PILOT`, `verifier CAL`, and `lab 1`, and verified every generated file:

- **Exact coverage:** 508 rows in `chunks.tsv`, 11 `DATA_ONLY` chunks skipped (0 prompts, 0 queue lines), 497 non-`DATA_ONLY` chunks generated with exactly 1 prompt file and 1 queue line (`ai-gateway/gemini/gemini-4-neon xhigh`) each (`rc=0`, empty stderr).
- **Exact class templates and special/calibration notes:** 352 `G` chunks (including `C-0001..C-0003`) received `XEN-FINDER.template.md`, 68 `D0` + 77 `BOOT` = 145 chunks received `XEN-FINDER-D0.template.md` (every one pointing to `XEN-FINDER.template.md` step 4 `a` to `l`), `C-0001..C-0003` only received `CALIBRATION CHUNK:` and stripped sections, and `X44-0078`, `X44-0025`, and `X43-0009` only received their `SPECIAL CHUNK:` notes.
- **No unfilled fields:** 0 unfilled `{...}` placeholders (and 0 `{...}` tokens at all) across all 497 finder bodies plus generated `XV-PILOT`, `XV-CAL`, and `XL-001`; every file begins with exact `REMOTE-LANE-HEADER.md`.
- **Sample parity:** all 11 files in `/srv/lanes/xenwave/orchestrator/samples/` (`XF43-0009`, `XF44-0025`, `XF44-0078`, `XF44-0085`, `XF44-0096`, `XF44-0140`, `XF44-0257`, `XFC-0001`, `XFC-0002`, `XFC-0003`, `XV-PILOT`) are byte-for-byte identical to fresh generator output.
- **Cleanup:** removed the scratch directory and verified it no longer exists.
