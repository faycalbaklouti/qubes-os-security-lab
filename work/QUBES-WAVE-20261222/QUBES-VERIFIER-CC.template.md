TASK: Code-correctness review of the possible defects that reviewer lanes {LANES} noted in Qubes OS source chunks {CHUNKS}. The reviewers were Gemini 4 Neon. You are the second reviewer, from another model family. For each noted location, decide from the code itself whether there is a real defect, which callers can reach it with which values, and whether existing code or prior QSBs/reports already cover it. Also re-check a sample of the functions those reviewers marked clean. This is a code-correctness review for the Qubes OS project's own audit, and executable work, not a context handoff.

INPUTS (all local on aws2; do NOT SSH to aws or perf3bm):
- each reviewer's lane dir `/srv/lanes/<lane>/`: `LEDGER.tsv` (one row per function), `CHECKLIST.md`, and `FINDINGS.md`, where each noted location starts with `## LEAD <id> | <path>:<line> | <summary>`. Read those header lines and the actual source code. Write your own description in plain code terms instead of copying the reviewer's wording;
- `/srv/lanes/qubeswave/`: `manifest.tsv`, the trees `trees/r44` and `trees/r43`, `chunks.tsv`, `scope.tsv`, `r43-delta.tsv`, `history.tsv`, `ledger_check.py`, and `/srv/lanes/qubeswave/venv/bin/python /srv/lanes/qubeswave/qubesidx.py`;
- duplicate references: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/`, and `/srv/lanes/qubeswave/ref/tracker/`.

CONTEXT FOR "REACH": under Qubes OS defaults, ordinary guests are isolated VMs communicating with dom0, GuiVM, VaultVM, USBVM, NetVM/ProxyVM, stubdoms, or peer qubes over vchan/Xen grants, qrexec RPC (stdin/argv/service arguments/environment), QubesDB, XenStore, X11/GUI protocol, USBIP/evdev, or file/menu/GPG transfer streams. dom0 is trusted. A value counts as peer- or guest-supplied when an unprivileged qube (or USBVM/NetVM/peer VM across a trust boundary) can choose it.

WORK
1. For each `## LEAD` line across {LANES}, check the code yourself:
   - Reach: which domains or callers can supply the inputs that reach this line under Qubes OS defaults? Trace actual callers, RPC policy (`90-default.policy` / `qubes-rpc-policy`), and sanitization before this site.
   - Defect: is the code actually wrong here? For example an unchecked length/index, integer overflow/truncation, unvalidated path/symlink, missing `O_NOFOLLOW`, double-fetch of shared vchan/SHM memory, shell word-splitting/option injection, missing ownership/authorization check, partial state update on error, or resource leak.
   - Effect: what does the defect do when reached? For example wrong behavior, crash/hang of a shared daemon, cross-qube data exposure, policy bypass, or out-of-bounds memory access.
   - Other tree & prior coverage: does the other tree (`r43` vs `r44`) have the same code? Is it already fixed or covered in `history.tsv`, `ref/qubes-secpack/`, or `ref/tracker/`?
   Write one verdict line per lead in `VERIFY.md`, then your reasoning with exact `file:line`:
   `VERDICT <lead id>: refuted | code-note | needs-lab | confirmed-source | duplicate <ref>`
   - `refuted`: no defect, or the claimed values cannot reach this code path.
   - `code-note`: a real defect whose effect stays inside the calling qube, or requires dom0-local privilege with no untrusted input, or is purely functional/reliability with no cross-boundary effect.
   - `needs-lab`: a real cross-boundary defect reachable by guest/peer-supplied input where only a runtime harness or live Qubes test can confirm the exact effect. Describe the decisive observation a test should check (describe only; write no exploit/PoC code).
   - `confirmed-source`: the source code alone establishes the defect, cross-boundary reach, and effect beyond doubt. State why no runtime test is needed. Prefer `needs-lab` when in doubt.
2. Similar code (variant search): for every lead you did NOT refute or mark duplicate, run:
   `/srv/lanes/qubeswave/venv/bin/python /srv/lanes/qubeswave/qubesidx.py similar <tree>:<repo>/<path>:<function>`
   and two `qubesidx.py query` searches describing the code pattern, and check the top hits across all 14 repos. Write each new defect location found in `VARIANTS.md` as `## LEAD V-{GROUP}-<nn> | <path>:<line> | <summary>`, followed by its own `VERDICT` line.
3. Sample of clean rows: from each reviewer's `LEDGER.tsv`, pick 3 rows with verdict `clean`, chosen reproducibly with `shuf -n 3 --random-source=<(yes {GROUP})`. Re-review those functions yourself and record each in `SPOTCHECK.tsv`:
   `lane	function	reviewer_verdict	your_verdict	reason`
   If a clean row should have been a lead or misses an untrusted input path, add that lane to `REDO.tsv` (`lane	function	reason`).
4. Run `python3 /srv/lanes/qubeswave/ledger_check.py <chunk_id> /srv/lanes/<lane>/LEDGER.tsv` on each reviewer's ledger and add any failure to `REDO.tsv` with `(whole ledger)` as the function.

DELIVERABLE (in `/srv/lanes/{LANE}/`):
- `VERIFY.md` (verdict lines first), `VARIANTS.md`, `SPOTCHECK.tsv`, and `REDO.tsv` (header only if no redo needed);
- `SUMMARY.md`: counts per verdict, spot-check agreement rate, and the model you ran on;
- `STATUS` (written last): `done: <n> leads verified, <k> needs-lab, <c> confirmed-source, <r> redo` or `blocked: <reason>`.

CONSTRAINTS: Code-correctness review only (no live lab runs, no exploit/PoC code, no SSH to `aws`/`perf3bm`, no edits to reviewers' files, no git push, no GitHub/Matrix posts, no subagents). Print `WORKING: {LANE} - <phase>` before long passes.

STOP WHEN: every LEAD line across {LANES} has a VERDICT line, every reviewer lane has 3 sampled clean rows (or all its clean rows if fewer), `ledger_check.py` is re-checked, and `SUMMARY.md` + `STATUS` exist.
