# XEN-LABKIT-FIX-20261221 summary

The fixed Xen lab kit is ready to install in `/srv/qubes-lab/xenlab-fix/` on the lab host: `bin/xenlab`, `build/mkimage.sh`, `build/provision.sh` and `README.md`, with the kit as it was in `ORIG/`. All six blocking points and five of the six non-blocking points are fixed. N2 is done in part: its rebuild-only items wait for the next image build. Nothing is installed, and the live kit and the lane VMs that ran during the tests are unchanged.

## Files in this lane folder

| File | What it is |
|---|---|
| `CHANGES.md` | One paragraph per review point: what changed and why |
| `TESTS.md` | The checks, before (original script) and after (fixed script), with their decisive output |
| `PATCH.diff` | `diff -ru -x ORIG ORIG .` in `/srv/qubes-lab/xenlab-fix`: the four changed files, 639 lines |
| `INSTALL.md` | Atomic install steps, the checks afterwards, and the rollback |
| `tests/` | Every log (`tA-static-*.log` to `tF-final-*.log`), the kit snapshots `kit-before.txt` and `kit-after.txt`, the image sums, and the test VMs' run directories (`run-kitfix/`) |
| `scripts/` | The test scripts, the kit snapshot script, and the harness copies of the original `xenlab` and `mkimage.sh` |
| `STATUS` | One line, written last |

## What the orchestrator should know

- Install only after a review by another model family; everything here was written by Claude Opus 5.5. Use INSTALL.md: `mv` from a temporary name, the script last, because bash reads a running script from its file.
- The tests found the main cause of the masking that B4 describes. It isn't triple faults. QEMU's q35 chipset has a TCO watchdog that dom0's `iTCO_wdt` driver keeps running, so about a minute after a dom0 or Xen crash it resets the VM, which then boots clean. That happened to 3 of 3 crashed test VMs, 45 to 75 seconds after the crash. `start` now passes `-global ICH9-LPC.noreboot=true`, and a crashed VM then stayed halted for the 165 seconds it was watched. Lab results gathered so far with `xenlab dmesg` more than a minute after a crash may show only the clean boot after the reset. The crash itself is still earlier in `run/NAME/serial.log`.
- B2's abort case doesn't happen: bash doesn't apply `set -e` inside `$(free_port)`, so the original prints a `cat` error and carries on. The lock in `stop` is the part of B2 that matters.
- The new `dmesg` exits 1 when it couldn't read `xl dmesg`, and `ssh`, `copy`, `xtf`, `console` and `reboot` refuse VMs whose QEMU is gone. Lanes with scripts that call these may notice. INSTALL.md lists every visible change.
- Not done: `images/XENLAB.SHA512SUMS` doesn't exist yet (INSTALL.md step 2 writes it). Until it does, `start` records `image_sha512=unknown` and prints a warning. N2's `BUILD_INFO` file and a clean image rebuild wait for the next image build. No `restrict=on` network option was added for N5, which the README documents instead.
- `ops_sync.py` and `RESUME.md` don't map the kit yet (the kit lane noted that too). After the install, `/srv/qubes-lab/xenlab/{bin,build,README.md}` could be added there.

## How the work was checked

- Phase B ran an earlier build of `bin/xenlab` (`aebc89e6`). It showed that a crash followed by a reset was missed, which led to the final crash helpers and the watchdog setting. The checks that later changes touched ran again on the final build `e9991b57` (phase A and phase F) or on `c3814bf1` (phases C to E, which differ from the final build only in the panic reason line and the watchdog setting). TESTS.md says which result came from which build.
- At most two VMs ran at once, `kitfix-1` and `kitfix-2`, in their own run directory (`XENLAB_RUN`), and every start and stop took the kit's own lock, so no start raced a lane's start. `lab-capacity.sh 16` said `CAPACITY OK` before each phase with VMs. Both VMs are stopped, and no kitfix QEMU runs.
- The kit's files, its lock (size and time), its `xenlab list`, and both lane VMs (pid, port, start time, `info`) are the same before and after. Under the kit, only those two VMs' own serial logs and disks changed (TESTS.md, "The live kit").
- shellcheck at warning level is clean on the three changed scripts, as it was on the originals. `bash -n` passes on all of them.

## Hosts

| Host | boot_id | What ran there |
|---|---|---|
| aws2 (`qubes-lab-aws2`) | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` | this session, the edits, shellcheck |
| aws (`<cloud-host>`) | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` | the fixed copy, all tests and VMs; KSM off (`ksm/run 0`) throughout |

No other host was used, no bare-metal host was touched, and no VM that this lane didn't start was stopped, started or changed.

## Skills and checks

- Skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality, 2026-12-21T10:04Z. There was no context compaction. The kit is not a Qubes repository, so no repository guide exists for it under the code skill's references.
- `style-check --kind issue` ran on README.md, CHANGES.md, INSTALL.md and TESTS.md as information. Every FAIL is a rule for public posts: the missing AI-disclosure line, internal paths, run IDs, lab host names, a model name in INSTALL.md, and KSM in a setup table. These files are internal records and an internal README whose job is to name the host and its paths, and none of them is posted. Of the WARNs, I fixed the long sentences and semicolons in CHANGES.md, INSTALL.md and TESTS.md. The rest are identifier density and possessives, which follow from naming commands and files that lanes type.
- No council run and no judge queue item: this is internal lab infrastructure, and nothing in it goes out.

## Models per step

From this session's transcript (checked at 11:18 UTC): all 118 assistant messages are `anthropic` / `claude-opus-5-5`. No refusal fallback answered, and no Gemini or GPT model took part. The writer gate picked Opus 5.5 because Fable was unavailable at the start (`family.note`).

| Step | Model |
|---|---|
| Reading the review, the kit and the lane rules | Claude Opus 5.5 |
| The fixes in `bin/xenlab`, `build/mkimage.sh`, `build/provision.sh` and README.md | Claude Opus 5.5 |
| The test scripts and all test runs | Claude Opus 5.5 |
| Finding the watchdog reset and adding its fix | Claude Opus 5.5 |
| CHANGES.md, TESTS.md, INSTALL.md, this summary | Claude Opus 5.5 |

No second-family review of this work has happened yet. The review this lane answered was by Gemini 4 Neon (`XEN-LABKIT-REV-20261221`).
