# XEN-LABKIT-FIX2-20261221 summary

The round-2 fix of the Xen lab kit is ready in `/srv/qubes-lab/xenlab-fix2/` on the lab host, with round 1's fixed copy in `ORIG/`. Both blocking points (R2-B1, R2-B2) and all six non-blocking points (R2-N1 to R2-N6) are fixed, plus a reset check in `wait_boot` that the tests showed was needed. Nothing is installed: the live kit, its lock and the lane VMs that ran during the tests are unchanged.

## Files in this lane folder

| File | What it is |
|---|---|
| `CHANGES.md` | One paragraph per review point: what changed and why |
| `TESTS.md` | The checks, round 1's script against this round's, with their decisive output |
| `PATCH.diff` | `diff -ru -x ORIG ORIG .` in `/srv/qubes-lab/xenlab-fix2`: this round's changes to `bin/xenlab`, `build/mkimage.sh` and `README.md` |
| `FULL-vs-live.diff` | `diff -ru` from the live kit to the fixed copy (rounds 1 and 2 together), the change the install makes |
| `INSTALL.md` | Atomic install steps for rounds 1 and 2 together, the checks afterwards, and the rollback |
| `tests/` | Every log (`tS-static.log`, `tM-mkimage.log`, `tV1-reboot.log` to `tV4-lock.log`), the kit snapshots before and after, and the test VMs' run folder (`run-kitfix/`) |
| `scripts/` | The test scripts, the kit snapshot script, and the harness copy of the original script (`xenlab-orig`) |
| `STATUS` | One line, written last |

## What the orchestrator should know

- Install only after a review by another model family; all code and text here was written by Claude Opus 5.5. Round 1 was never installed, so the install puts in both rounds. INSTALL.md has the hashes, and `FULL-vs-live.diff` the whole change.
- R2-B2 had a second half that the review didn't name. A start whose VM was stopped and started again adopted the new start's VM: round 1's script reported success for the release build it had asked for, wrote `build=release` into `run/NAME/boot`, and `xl dmesg` showed `debug=y`. That happened in 3 of 3 runs (TESTS.md, phases V2 and V2b). `wait_boot` now keeps the QEMU pid it began with.
- A reset during `xenlab reboot NAME debug` boots the build chosen at start, because GRUB clears the one-shot entry on the first boot. Round 1's script then reported "rebooted into debug" while the release build ran. This round's script stops with "GRUB loaded Xen again while booting (a reset?)". A lane result gathered after such a reboot with round 1's or the original script may come from the wrong build; `serial.log` shows two `Loading Xen` lines after the reboot in that case.
- R2-N4 (a reboot connection that drops without closing) was not reproduced: in both rounds the connection closed cleanly, and the failed reboot took 12 to 14 seconds. The test only shows that the shorter keepalive keeps the normal path working.
- `images/XENLAB.SHA512SUMS` still doesn't exist (INSTALL.md step 2 writes it), so every test start printed the "no current checksum" warning.

## How the work was checked

- At most two VMs ran at once, `kitfix-1` and `kitfix-2`, in this lane's run folder (`XENLAB_RUN=.../tests/run-kitfix`). Every start and stop took the kit's own lock. `lab-capacity.sh 16` said `CAPACITY OK` before each phase with VMs.
- One test held the kit's lock on purpose: phase V4 ran a stand-in for a start's locked part that held it twice for 4 seconds, as round 1's tests did for 5 seconds. A lane start in that moment would have waited that long. No lane VM started or stopped within those windows, according to the lane VMs' start times. Phase V2b was meant to hold a stopped start inside the lock too, but start #2 had already finished, so nothing was held there.
- The kit's files, its `run/.lock`, its `xenlab list` and the lane VMs are compared in TESTS.md, "The live kit". Only lane VMs that lanes started or stopped themselves changed.
- `bash -n` passes on the three kit scripts, `shellcheck -S warning` is clean on them and on the test scripts. At info level, `bin/xenlab` has one more SC2015 note than round 1, on `kill -0 ... && kill -9 ... || true` in `stop`, where the `|| true` is meant to run in both cases.

## Hosts

| Host | boot_id | What ran there |
|---|---|---|
| aws2 (`qubes-lab-aws2`) | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` | this session, the edits, shellcheck |
| aws (`<cloud-host>`) | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` | the fixed copy, all tests and VMs; KSM off (`ksm/run 0`) throughout |

No other host was used, and no VM that this lane didn't start was stopped, started or changed.

## Skills and checks

- Skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, 2026-12-21 about 12:00 UTC, before the first edit. The kit is not a Qubes repository, so no repository guide exists for it under the code skill's references. There was no context compaction.
- `style-check --kind issue` ran on CHANGES.md, INSTALL.md, TESTS.md and this summary as information; its results are in `tests/style-check.txt`. These files are internal records for the orchestrator and the install reviewer and are not posted, so the FAILs that apply only to public posts (no AI-disclosure line, internal paths, lane IDs, host names, model names) are expected. I fixed the long sentences it named.
- No council run and no judge queue item: this is internal lab tooling, and nothing in it goes out.

## Models per step

From this session's transcript, counted at 13:44 UTC: 39 assistant messages from `anthropic` / `claude-opus-5-5` (11:48 to 12:18:53 UTC), then 48 from `ai-gateway-anthropic` / `claude-opus-5-5` (from 12:18:56 UTC). The retry engine moved the session to the second route, the same model, after a provider error. No refusal fallback answered, and no Gemini or GPT model took part.

| Step | Model |
|---|---|
| Reading the review, the kit, round 1's records and the lane rules | Claude Opus 5.5 (`anthropic` route) |
| The fixes in `bin/xenlab` and `build/mkimage.sh`, and the README changes | Claude Opus 5.5 (`anthropic` route; on the `ai-gateway-anthropic` route the pid check after each ssh attempt, the provision `wait $!` form and the `dmesg` branch for a missing `serial.log`) |
| The test scripts and all test runs | Claude Opus 5.5 (`ai-gateway-anthropic` route) |
| CHANGES.md, TESTS.md, INSTALL.md, this summary | Claude Opus 5.5 (`ai-gateway-anthropic` route) |

No second-family review of this round has happened yet. The review this lane answered was by Gemini 4 Neon (`XEN-LABKIT-REV2-20261221`).
