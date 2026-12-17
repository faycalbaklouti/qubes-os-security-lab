# EXP-U36-06C-20261217: item 06 (c) rerun on R4.4, with an independent verdict

Item 06 (c) now has an independent live verdict on Qubes OS R4.4: **present, and the missing lines depend on journald's rate limiting** (GPT 6.3 Astra, separate session, `verdict/VERDICT-GPT-06C.md`). With every counted run started in a fresh journald rate-limit window, the single-sender control stored 150 of 150 lines both before and after the flood. During the flood, the second sender got 151 `OK` replies but 0 of its 150 lines reached the journal. With rate limiting off, 150 of 150 were stored. So every EXP-U36 item from 01 to 06 now has an independent live verdict with a proof page, once the orchestrator publishes this folder.

## Result

| Run (dom0 log `06-C-u36c.log`) | journald | Second sender: OK replies / stored | First sender stored |
|---|---|---|---|
| C-1 second sender alone | default | 151 / 150 of 150 | none sent |
| C-2 both (the 06 (c) question) | default | 151 / 0 of 150 | 35,000 of 200,000 |
| C-3 second sender alone | default | 151 / 150 of 150 | none sent |
| C-4 both | `RateLimitIntervalSec=0`, `RateLimitBurst=0` drop-in in `/run` | 151 / 150 of 150 | 200,000 of 200,000 |

journald logged `Suppressed 165150 messages from session-2.scope` at 22:21:27Z, at the start of C-3. That is 165,000 first-sender lines plus 150 second-sender lines (GPT made the same check). Both senders' entries carry `_SYSTEMD_UNIT=session-2.scope`. The first run's lane reading is now shown, not just inferred: its control (06-3b) started 19 s after the flood, inside the 30 s default interval, and stored 0 lines; with a 40 s idle gap the control stores all 150.

## What ran, where

- Lab: the R4.4 lab of R44-LAB-EXP-U36-20261217 was gone, and aws3 and aws4 timed out over ssh at 22:10Z. I booted my own qcow2 overlay `u36c` on PERF-855-BEN's stopped stock R4.4 disk `/srv/e2e/p855/vm/p855.qcow2` on `aws`. That disk was installed from the same signed ISO Qubes-devel.202612061907. The same disk already backs PERF-QUBESD-STARTUP's running overlay, so I never booted p855 itself and never wrote to p855.qcow2, and I left a note beside its existing one while the overlay existed. Capacity at 22:13:54Z: `CAPACITY OK host=<cloud-host> private_labs=2/5 load=2.26/24 mem_avail=78G need=18G` (tracker `ops/tools/lab-capacity.sh`; `/srv/e2e/scripts/lab-capacity.sh` doesn't exist on aws). QEMU had 8 vCPUs, 16 GiB, `mem-merge=off`.
- KSM: off. The host showed `ksm_run=0` before and after, with the same host boot_id as run B (01ef7bf1-...), and dom0 showed `dom0_ksm_run=0` in every log header. dom0 boot_id was de060b30-a525-4d8e-9639-e53b8917cf77.
- Versions (V-C-u36c.log): identical to run B. qubes-core-dom0 4.4.1-1.99, qrexec 4.4.2-1.23, xen-hypervisor 4.22.0-1.18, kernel 6.18.68-1.qubes.34, with the same `rpm -V` baseline line; in the receiver, qubes-core-agent 4.4.2-1.42.fc44 and systemd 259.10. All 12 hashed qubesd and add-on files were recorded. The disk has no Whonix qubes and four halted `e2e-p855-f*` qubes; item 06 uses neither.
- Kit: copied unchanged (`sha256sum -c` 30 OK). One new step file, `steps/06-C.sh` (sha256 4ebb7fc0...), uses the kit's helpers and the same qubes, policy file, senders, counts and timing as 06-B3. The only differences are a 40 s idle gap before each counted run and a second control after the flood.
- Timeline: 06-C ran from 22:17:04Z to 22:22:42Z, and `cleanup.sh` at 22:22:43Z left no e2e-u36v qube or policy file, the same `rpm -V` line, and qubesd active. dom0 powered off cleanly (Xen "Entering ACPI S5 state"), QEMU was gone and `/srv/e2e/u36c` plus my backing-file note were removed by 22:24:27Z. p855 and the other lane's overlay were not touched.

## Verdict session

As in run B, a separate session ran `openai/gpt-6.3-astra` with thinking high and `--no-model-fallback`, using `--no-extensions --no-context-files --no-skills --no-prompt-templates` and the `read` tool only (`verdict/command.txt`). It ran outside this lane's transcript, from 22:23:56Z to 22:24:20Z, with rc=0. It made 2 assistant messages, both GPT 6.3 Astra, one read of its input and no other tool call; there were no errors and no retries (`VERDICT-GPT-06C.models`).

The input `gpt-input-06C.md` was built by `build_input.py`. It holds, as written in the plan, the item 06 behaviour paragraph, question (c) and rule (c), plus one neutral paragraph of recorded facts, the raw log and the step script. The facts paragraph says the earlier control started 19 s after the flood and stored no lines. It also gives journald's documented 30 s default, but it doesn't say which outcome to expect.

## Proof folder for the judge

`/srv/qubes-lab/runs/completion-20261212/EXP-U36-06C-20261217/proof-for-publish/QubesOS__EXP-U36-live-verdict-06c/`, to be published as `proofs/QubesOS__EXP-U36-live-verdict-06c` (24 files; per-file sha256 manifest dd06c85ea255c9a3..., identical to the copy built on aws2; README.md sha256 ca041b8deb81b87d0414a57f9364901681c7c9f64bc93ca1dec0cc961fe0d96b). It holds `proof-raw/` (06-C log, step script, sender outputs, V and cleanup logs, SHA256SUMS-06C, which checks in place, the kit helpers used, and host L0 lines and the QEMU machine options) and `verdict/` (input, answer, models record, command, event stream, input builder). The published folder `proofs/QubesOS__EXP-U36-live-verdict/` was not edited. Its item 06 table still says (c) "inconclusive", so the orchestrator may want that page to link to this folder.

Checks:

- style-check `--kind issue` on README.md gives 0 FAIL and 1 WARN (lead names code). The lead names `qubes.Log`, the service's own project term, which the reader needs in order to place the behaviour, so it stays.
- `render_md.py --check` gives 0 errors and 0 warnings. I looked at desktop and phone renders, light and dark (lane dir `render/`). The table puts the decisive column second so it stays visible on a phone.
- `verify_readme.py` (copied from R44-LAB-EXP-U36) finds all 4 excerpt lines verbatim in the raw files after the role mapping, and all 13 file links resolve. The cross-link to the six-check page is an absolute tracker URL on `main`, because `render_md` rejects `../`.
- `git -C /srv/qubes-lab/tracker check-ignore --stdin` on all 24 paths returned rc=1, so no file is ignored.
- The scan for addresses, host names, keys and tokens had no hits except the virtualization host's EC2-style hostname in the L0 lines, which I replaced with `virt-host`. The verdict session's working path `/srv/gpt-oneshot/EXP-U36-06C/try1` stays in `command.txt`, the models record and the event stream, as run B's published files carry theirs. The raw logs keep the lab qube names, and the README names the qubes by role with a mapping table.
- No council round: nothing here is sent out, and the brief queues nothing. The README is a proof page for the orchestrator's judge.

## Models, from the transcripts

| Step | Model |
|---|---|
| Lab setup, the rerun step 06-C.sh, running it, cleanup, the verdict input and its builder, README, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): all 55 assistant messages in this lane's `out.jsonl`, no other model |
| Verdict on 06 (c) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, thinking high), `--no-model-fallback`, 2 assistant messages, no other model |

## Owed to a maintainer

Nothing in this lane answers a maintainer. I posted, queued and mailed nothing.

## Files in this lane dir

`SUMMARY.md`, `STATUS`, `proof-for-publish/QubesOS__EXP-U36-live-verdict-06c/`, `raw/dom0/` (everything copied from the lab dom0, including the kit `bin/` and `steps/06-C.sh`), `raw/host/` (L0 lines unredacted, boot output, lab setup script), `gpt-runs/try1/` (the verdict run as it ran), `lane-tools/` (06-C.sh, build_input.py, run_gpt.sh, extract_gpt.py, verify_readme.py, setup-u36c.sh, NOTES.md), `render/`.
