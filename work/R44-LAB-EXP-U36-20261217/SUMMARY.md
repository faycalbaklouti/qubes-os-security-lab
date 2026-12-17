# R44-LAB-EXP-U36-20261217: environment B of the EXP-U36 plan on Qubes OS R4.4, with verdicts

Environment B of `EXP-U36-PLAN/NEUTRAL-TEST-PLAN.md` ran on 17 December 2026 on a fresh Qubes OS R4.4 development install (Qubes release 4.4.1 (Rdevel), signed ISO Qubes-devel.202612061907, updated from the development `current-testing` repositories) in a throwaway nested VM on the lab host `aws`. Items 01, 02, 05 and 06 ran in full, and GPT 6.3 Astra judged the recorded outputs: it answered every item, including item 05, which it declined in the first run. The proof page now reports both releases and is ready for the judge to publish. Council round 4, which the orchestrator granted because the page changed after round 3, is clean on the exact final page: README.md sha256 `1b780fa58881638b9ca4647d71f1bf1931ef80713e54f13fa3a18cc7182ffa1f`, unchanged by the round. Nothing was posted, and no queue item was made (non-security; the proof folder is listed below).

## Results (from `verdict/B/VERDICT-GPT-B.md`, GPT 6.3 Astra)

| Item | R4.4 verdict | Notes from the answer file |
|---|---|---|
| EXP-U36-01 | present in all four cases (A, B, K, N) | A6 to A7 has no fresh identity reading, so A1 to A2 carries case A's identity condition |
| EXP-U36-02 | present on both paths | new disposable `disp3642` (path 1) and replacement `disp1964` (path 2) stored a TemplateVM as `active_template`; each following qubesd restart failed (NRestarts=5) until `02-B-recover.sh` removed it |
| EXP-U36-05 | description (i), the plan's present case, for both parts on both releases | the `@dispvm` call after C4 came from `dvma` on both; the non-ASCII digit gives `guest_rc=1` with a permission-denied warning on 4.3.2 and `guest_rc=2` with `ProtocolError('Update count is not a digit')` on R4.4 |
| EXP-U36-06 | (a) absent, (b) present, (c) neither verdict, (d) present, (e) `/home/user/relative.log` | (c): the single-sender control also stored 0 of 150 lines with default journald settings; with rate limiting off both senders' lines were all stored |

Item 06 (c), my reading, not verified: both senders' journal entries carry `_SYSTEMD_UNIT=session-3.scope`, and 06-3b starts right after the 200,000-line flood, so the control probably ran inside the same journald rate-limit window. A rerun of 06-B3 with a pause longer than `RateLimitIntervalSec` (30 s by default) before 06-3b would tell.

Items 03 and 04 were not run on R4.4 (the brief named 01, 02, 05 and 06). Their 4.3.2 verdicts from the first run stay on the page.

## Proof folder for the judge

`/srv/qubes-lab/runs/completion-20261212/R44-LAB-EXP-U36-20261217/proof-for-publish/QubesOS__EXP-U36-live-verdict/` (133 files). As the brief asks, the same folder also replaced `EXP-U36-LIVE-RUN/proof-for-publish/QubesOS__EXP-U36-live-verdict/` in place; the two copies are byte-identical (per-file sha256 lists compared again at 19:06:10Z: 133 files each, manifest sha256 `ad45372bd90f6c9febffc8122cbeccd6c3eb8fd82ea11663739424f0781bdbbc`). Publish it once, as `proofs/QubesOS__EXP-U36-live-verdict`. The earlier 4.3.2-only folder (never published) is kept in `backup/EXP-U36-LIVE-RUN-pfp-before.tar`.

Changes against that earlier folder: `README.md` rewritten for both releases; the R4.4 raw records added (`proof-raw/00/B/`, the B logs and the A3 screenshot in `proof-raw/01`, `02`, `05`, `06`, and `verdict/B/`); the run notes of items 01 to 06 and `proof-raw/00/NOTES.txt` updated to the current state; `proof-raw/00/aws4-reachability.txt` (why B didn't run at 02:50Z) removed, as it no longer applies.

Checks on the final folder:

- `verify_readme.py` (lane-tools/), run again in round 4: all 51 excerpt lines found verbatim in the raw files after the role-name mapping, 24 links and 7 anchors resolve, 37 inline code spans found.
- `style-check --kind issue` on README.md, run again in round 4 on aws2 (spaCy installed): 0 FAIL, 1 WARN, exit 0. The WARN (S11) counts the part labels "(a)" and "(e)" in "Parts (a) to (e) are inapplicable on this 4.3.2 build." as parentheticals; they are labels, so the sentence stays. The run notes `proof-raw/*/NOTES.txt` are raw records like the logs (lab qube and host names, the kit's directory, the model of the run) and aren't meant to pass the issue check.
- `render_md.py --check`: 0 errors, 0 warnings; desktop and phone renders, light and dark, looked at (`render-final/`). The summary table puts the verdict columns first so they stay visible on a phone.
- Secret and address scan (`lane-tools/scan_folder.py`): no secret or identifier hits; the address-like hits are package versions in `update.log` and the rpm lists (for example `dnf5-<public-ip>`); mirror IP addresses in `update.log` were replaced by "(IP: removed)" and the virtualization host's EC2-style hostname by `virt-host`.
- `git -C /srv/qubes-lab/tracker check-ignore`: no file of the folder is ignored.
- Screenshots looked at: `proof-raw/01/01-A3-dialog.png` and the two initial-setup screens, all full-screen captures of the lab's display.

Council `R44-LAB-EXP-U36-PROOF` (records in `COUNCIL/R44-LAB-EXP-U36-PROOF/`, each round with SUMMARY.md and RESPONSES.md): round 1, plan, blocking with 2 points, both answered; round 2, prose (cut and reader test), clean; round 3, prose, clean; round 4, prose, clean, granted by the orchestrator (`GRANT-ROUND-4`) because the page changed after round 3. Round 4 ran on the exact final page, with round 3's context plus the round-3 input and a diff from it. None of its 13 edits was taken (11 are new wording) and no round-3 wording was restored, so the page is byte for byte the round-4 input (round-4/RESPONSES.md answers every point). As in rounds 2 and 3, its reader read the cut text; the title, lead and summary table it restated are the page's own, except for ", listed under item 06". Critic and reader in every round: GPT 6.3 Astra, run with `--no-model-fallback` (council.py accepts an answer only when the assigned model gave it).

For the disclosure: 14 sentences on 13 lines of the page carry the shortened wording of GPT 6.3 Astra's round-3 cut review (line 249 with one restored clause). In round 4 Claude Opus 5.5 checked every line changed after round 3 against the raw files it describes and found each correct, the `Suppressed` line of item 06 (c) and the session sentence at line 18 included; round-4/RESPONSES.md has the table with the evidence lines.

## The R4.4 environment

| | |
|---|---|
| Host | lab host `aws`; capacity check 14:45Z "CAPACITY OK host=ip-10-77-1-179 private_labs=1/5 load=7.10/24 mem_avail=97G need=20G"; aws3 and aws4 timed out over ssh at 14:39Z |
| ISO | Qubes-devel.202612061907 (copy of PERF-855-BEN's download), GOODSIG and VALIDSIG 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB on the ISO and its DIGESTS, SHA-256 and SHA-512 match |
| VM | `u36v` under `/srv/e2e/u36v`, QEMU q35 with emulated VT-d, 8 vCPUs, 16 GiB, `mem-merge=off`, no USB controller; encrypted unattended install (second attempt; the first stopped at a passphrase prompt) |
| Setup | kickstart choices; USB qube unchecked (no USB controller); qrexec timeout 600 s for the system qubes, as in the plan's saved image |
| Update | dom0 from `qubes-dom0-current-testing` (59 packages, rc=0, then `--check-only` rc=0); fedora-44-xfce `dnf -y upgrade` and debian-13-xfce `apt-get upgrade` rc=0; Whonix 18 templates left as installed (99.0.0-202609241237 on the ISO), as the plan says; reboot to the new kernel |
| Versions | kernel 6.18.68-1.qubes.34.fc41, xen-hypervisor 4.22.0-1.18.fc41, qubes-core-dom0 4.4.1-1.99.fc41, qubes-core-qrexec-dom0 4.4.2-1.23.fc41, python3-qubesadmin 4.4.3-1.68.fc41, addon-whonix 4.4.0-1.4, addon-kicksecure 4.3.2-1.6; fedora-44-xfce qubes-core-agent 4.4.2-1.42.fc44 |
| Upstream | all 12 hashed qubesd and add-on files match `origin/main` of the audited clones (qubes-core-admin fb2b66d8, addon-whonix cc2b368, addon-kicksecure a889f19) |
| KSM | off: dom0 `ksm/run` 0 in every log header; virtualization host `ksm_run=0` and QEMU `mem-merge=off` at all three L0 readings (15:11, 16:17, 16:54Z). The plan expected KSM on at its host. No R4.4 result is a timing or memory result |
| dom0 boot_id | 53318411-0d68-4726-8fae-9c549fde4274 (after the reboot); virtualization host boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 |
| Run | V.sh 16:23:52Z, items 16:24:51Z to 16:52:13Z, cleanup 16:52:54Z |

Deviations from the plan: the lab was built from the ISO instead of the saved image on aws4 (unreachable); no USB qube; KSM off; the recovery script of item 02 ran after each path, so its two logs carry the path in their names; after the reboot the disk passphrase was typed with `ui.py` because the unlock helper mistook an early `cryptsetup.target` line for the switch to the real root; the plan's RESULTS.md and results.json were not written, because the verdicts come from the judging model. The kit itself ran unchanged (sha256 check in and outside dom0, 30 files).

Cleanup: `cleanup.sh` left no e2e-u36v qube or policy file and the same `rpm -V` line as at the start; QEMU exited at 16:54:43Z; `/srv/e2e/u36v` was deleted (absent at 17:09:49Z and at 17:34:56Z, no u36v process or unit; `CLEANUP.txt`). On aws2, this lane's scratch, temporary files and GPT run directory are removed; everything kept is in this lane dir.

## The verdict run

One session, `openai/gpt-6.3-astra` with thinking high, `--no-model-fallback`, `--no-context-files --no-skills --no-prompt-templates --no-extensions`, its only tool `read` (`verdict/B/command.txt`), 16:53:38Z to 16:56:11Z, rc=0. It made four read calls on its input (offsets 1, 625, 1019, 1524) and no other tool call; 3 assistant messages, all from GPT 6.3 Astra. The input (`verdict/B/gpt-input-B.md`) was built by script (`lane-tools/build_gpt_input.py`) in the form of `EXP-U36-LIVE-RUN/gpt-input.md`: the plan's decision rules, one paragraph of recorded environment facts, the R4.4 logs verbatim, and for item 05 numbered functional questions (`lane-tools/q05.md`) with the 4.3.2 log as well. The published transcript `gpt-transcript-B.jsonl` is the run's event stream without the streaming deltas and status events, with the run path replaced by `<run dir>`; the raw stream is in `gpt-runs/try1/events.jsonl`. Before it, a probe run at 15:30Z checked the command on a one-line test file (`gpt-runs/probe-run`, answer "banana").

## Models, from the transcripts

| Step | Model |
|---|---|
| Capacity check, ISO check, lab install, setup and update, the B run and its records, the GPT input script and the item 05 questions, the redaction, the proof page and run notes, this summary | Claude Opus 5.5: `anthropic/claude-opus-5-5` 14:37 to 17:02Z, then the same model over `ai-gateway-anthropic` from 17:03Z after a provider failover; no other model in this lane's transcript |
| R4.4 verdicts and the item 05 answers for both releases | `openai/gpt-6.3-astra` (thinking high), no fallback |
| Probe of the verdict command | `openai/gpt-6.3-astra` |
| Council rounds 1 (plan), 2, 3 and 4 (prose cut and reader test) | `openai/gpt-6.3-astra`, `--no-model-fallback` |
| Shortened wording of 14 sentences kept on the page (round-3 cut review) | `openai/gpt-6.3-astra`; checked against the raw files in round 4 by `anthropic/claude-opus-5-5` |
| Round-4 resume: the check of the changed lines, round-4/RESPONSES.md, the SUMMARY, NOTES and STATUS updates | `anthropic/claude-opus-5-5`: all assistant messages in this session's transcript `out.jsonl` (28 at 19:06Z), no other model |
| Environment A run and its verdicts | as recorded by EXP-U36-LIVE-RUN (`verdict/VERDICT-GPT.models`) |

## Owed to a maintainer, for the orchestrator (priority: maintainer)

On QubesOS/qubes-core-admin#1041, ben-grande wrote on 16 Dec 14:11Z "@faycalbaklouti Try this", about having the Whonix and Kicksecure add-ons defer their tag update themselves. Lane RESUBMIT-V3-core-admin-2, which took that up, is blocked: "live Qubes OS 4.4 run for the add-on try on #1041 needs aws4 (only 4.4 lab image) or aws3, both unreachable". This lane shows that an R4.4 lab can be built on `aws` itself in about 90 minutes (install 8.5 min, first boot and initial setup 27 min, update 25 min, reboot 8.5 min). The complete scripts, with the lab-only passwords, are in `raw-B/host/bin/` (prep, kickstart install, boot, unlock helper, ui.py, wait-dom0, labfix, update, reboot, desktop, step runners), and `NOTES.md` lists the order and the two pitfalls (the passphrase prompt on the console without an encrypted layout; the unlock helper after a reboot). The R4.4 item 01 result here, on qubes-core-admin fb2b66d8 with addon-whonix cc2b368 and addon-kicksecure a889f19, is the "before" state for that try.

Threads checked before writing: the GitHub snapshot taken 16:53:03Z shows no comment or review on #1041 after ben-grande's (the PR was last updated 16 Dec 19:00:41Z); in the snapshot of 10:10Z, checked at 14:47Z, qubes-issues#11418 had no comments. Checked again at 19:06Z in the newest snapshot (still the one taken 16:53:03Z): #1041 last updated 16 Dec 19:00:41Z and #11418 16 Dec 08:10:34Z, so nothing new on either. Nothing in this lane answers either thread, and nothing was posted.

## Files in this lane dir

`SUMMARY.md`, `STATUS`, `NOTES.md` (working notes), `CLEANUP.txt`, `proof-for-publish/QubesOS__EXP-U36-live-verdict/`, `proof-plan/PLAN.md` (the page plan), `raw-B/` (every B log, dom0 side files, the qubes.xml backups of the recovery runs, host logs and screenshots), `gpt-runs/` (probe and try1, raw event streams), `lane-tools/` (input builder, extractor, scans, verify_readme.py, council staging, and `round4-evidence1.sh` to `round4-evidence3.sh` with their `.out` files, the raw-file checks of round 4), `lab-scripts/`, `render-final/`, `backup/`.
