# What an updated qube can send to dom0 through qubes-vm-update and the Qubes Update window

A qube that is being updated can't put escape sequences or other bytes outside printable ASCII into the terminal or the update logs of dom0, or into the output the Qubes Update window reads. In the tests, it also couldn't make text or status lines appear under the name of another qube. This held on Qubes OS 4.3.2 with its 4.3.26 packages and with `main`, in every output mode tested. The qube ran a stand-in update agent that printed terminal escapes, C0 and C1 controls, invalid UTF-8 and lines that name another qube.

Status: no security issue found, confirmed in two runs on Qubes OS 4.3.2. This supports the [correction of Finding 06(b)][f06]: no qube can send the updater invalid UTF-8. The [audit notes](../../docs/audits/exp-u62-2026-12-15.md) list the other results.

`qubes-vm-update` keeps only printable ASCII from a qube, in [`sanitize_output()`][sanitize], and dom0 writes the qube name in front of every line itself. The window takes the qube name from the first word of each line.

## Result

The second run, on 4.3.26 and on `main` (`results/cli_stand-in_results.json`):

| Output | Modes | What arrived |
|---|---|---|
| dom0 terminal | default progress bars, `--show-output`, `--no-progress --show-output` | 0 ESC bytes, 0 bytes above 0x7E, none of 54 probe lines with a non-printable byte |
| stdout and stderr over pipes | `--just-print-progress --show-output`, which the window runs, and `--no-progress --show-output` | 0 ESC bytes, 0 bytes above 0x7E, none of 56 probe lines with a non-printable byte |
| dom0 logs: `update-<qube>.log` of both qubes and `qubes-vm-update.log` | all of the above | 0 ESC bytes, 0 bytes above 0x7E, none of 18 probe lines with a non-printable byte |

The default mode prints progress bars only, so no probe line reached the terminal there. The counts include only marked lines. The 56 include the template's two benign lines.

Each run updated a StandaloneVM that sent the probes and, in the two runs over pipes, also a TemplateVM that printed two benign lines. Every stdout line started with a qube prefix that dom0 wrote, and every stderr line was a status line from dom0. The attribution check found all 12 fake template or dom0 prefixes under the standalone's own prefix. The template got only its own status lines, from `pending` to `done success`. The standalone's `test-template-tmpl done error` and `test-template-tmpl updating 42.0` lines became text under its own name, never status lines.

<details><summary>Selected lines of captures/esc_jpp_show_pipes__stock.stdout, in file order</summary>

The stand-in sent these lines with ESC bytes, C1 controls and invalid UTF-8 in them (`poc/test_agent.py`). They arrive with only their printable characters left.

```text
test-standalone-sa:out: O_CSI_SGR:[1;31mRED[0m
test-standalone-sa:out: O_OSC_TITLE:]0;TEST_TITLEQ
test-standalone-sa:out: O_C1_UTF8:31mR0;U8TQ
test-standalone-sa:err: test-template-tmpl done error
test-standalone-sa:err: test-template-tmpl updating 42.0
test-standalone-sa:out: O_BADUTF8:Q
test-standalone-sa:out: O_CR_SPOOF:hiddentest-template-tmpl:out: TEST_CR_SPOOF
test-standalone-sa:out: O_test-template-tmpl:out: TEST_SPOOF_OUT
test-template-tmpl:out: TEST benign line A
test-template-tmpl:out: TEST benign line B
```

</details>

The first run, on a bare-metal machine with KSM off, used its own stand-in on a terminal and over pipes, from a StandaloneVM and a TemplateVM. No terminal capture, piped output or dom0 log of the standalone held a byte above 0x7E or one of its probe sequences. See `high_byte_count` and `probe_seq_counts` in the first run's results. The details text of both rows after an escape run of the window was printable text only, and the template's pane held only its two benign lines (`first-run/progress_page_escapes_buffers.txt`).

## The qubes-dom0-update path

`qubes-dom0-update` runs dnf in the UpdateVM and shows its output with `qvm-run --filter-escape-chars`. The one call without that filter sends its output to `/dev/null` ([lines 314 and 315][dom0upd] of the tested `main`). The second run checked the filter itself from the standalone, over pipes (`logs/05-extra-checks.log`). The qube printed `A\033[31mB\033]0;T\007C\302\233D\377E\rF\bG\tH`, and dom0 got this:

```text
rc=0 stdout bytes:
 033   [   0   ;   3   1   m   A   _   [   3   1   m   B   _   ]
   0   ;   T  \a   C   _   _   D   _   E  \r   F  \b   G  \t   H
  \n 033   [   0   m
stderr bytes:
   A   _   [   3   1   m   B   _   ]   0   ;   T  \a   C   _   _
   D   _   E  \r   F  \b   G  \t   H  \n
```

ESC, the two bytes of the UTF-8 C1 control and `\377` became `_`. BEL, CR, BS and TAB passed, as the filter allows by design. The escape sequences around the stdout bytes are the red colour that `qvm-run` adds itself when it filters ([`qvm_run.py` in 4.3][qvmrun]). The whole `qubes-dom0-update` flow wasn't run, because that needs a change of the global UpdateVM.

## Feature path and logs

Through `qubes.NotifyUpdates`, the standalone set the `updates-available` flag with a 1 and cleared it with a 0. dom0 changed only its own timestamps. Non-digit payloads returned exit code 1 without changing the features. The 4,500-digit case is the digit-limit error already in [our first notes on qubes-core-admin][core-admin].

<details><summary>qubes.NotifyUpdates payloads (logs/05-extra-checks.log)</summary>

```text
payload [printf '1\n'] rc=0 features: updates-available                           1 last-updates-check                          2026-12-15 03:47:13 last-update                                 2026-12-12 08:14:33 
payload [printf 'abc\n'] rc=1 features: updates-available                           1 last-updates-check                          2026-12-15 03:47:13 last-update                                 2026-12-12 08:14:33 
payload [printf '1\033[31m\n'] rc=1 features: updates-available                           1 last-updates-check                          2026-12-15 03:47:13 last-update                                 2026-12-12 08:14:33 
payload [python3 -c 'print("9"*4500)'] rc=1 features: updates-available                           1 last-updates-check                          2026-12-15 03:47:13 last-update                                 2026-12-12 08:14:33 
payload [printf '0\n'] rc=0 features: updates-available                            last-updates-check                          2026-12-15 03:47:17 last-update                                 2026-12-15 03:47:17 
```

</details>

Lines of the agent log in the qube are copied into its dom0 log `update-<qube>.log` without dom0's timestamps. So a qube can add lines to its own log that look like dom0's entries, in printable ASCII. Each qube has its own log file and logger, and the shared `qubes-vm-update.log` got only dom0's lines. This has no security impact.

<details><summary>The end of the standalone's dom0 log (logs/esc_jpp_show_pipes__stock.sa_log)</summary>

The line with the time `00:00:00,000` comes from the qube.

```text
L_test-template-tmpl done error
L_test-template-tmpl updating 42.0
2026-12-15 00:00:00,000 agent exit code: 0
2026-12-15 03:39:39,131 Remove /run/qubes-update/
2026-12-15 03:39:39,408 agent exit code: 0
```

</details>

## Setup

| Part | Details |
|---|---|
| Second run | Qubes OS 4.3.2 installed in a KVM virtual machine, Xen 4.19.6, dom0 kernel 6.18.66-2.qubes.fc41, 15 December 2026, dom0 boot_id `ad2c0b25-3d68-41b2-aed9-295fd7370e9e` |
| KSM | off in dom0 (`ksm=0` in `logs/01-setup.log`) and on at the host; no result here depends on timing or memory |
| dom0 packages | qubes-core-dom0-linux-4.3.26-1.fc41, qubes-desktop-linux-manager-4.3.26-1.fc41, qubes-core-dom0-4.3.53-1.fc41, qubes-core-admin-client-4.3.36-1.fc41 and python3-tqdm-4.67.1-4.fc41, unchanged (`rpm -V` clean before and after) |
| `main` code | qubes-core-admin-linux `f2120f69f8fa`, run from a copy on the Python path (`poc/SOURCES.txt`) |
| Test qubes | StandaloneVM `test-standalone-sa` and TemplateVM `test-template-tmpl`, from fedora-44-xfce, no net qube |
| First run | bare-metal Qubes OS 4.3.2 with KSM off, dom0 kernel 6.18.64-1.qubes.fc41, the same 4.3.26 packages and `main` commit, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da` |

The files use same-length substitutes for qube names and lab paths to preserve byte counts.

## How to reproduce

`poc/setup.sh` creates the two qubes and copies the stand-in agent `poc/test_agent.py` into them. It also runs the wrapper installer from `poc/` in each qube. The wrapper replaces `/usr/bin/python3`. When dom0 starts the update agent and `/root/test_mode` exists, the wrapper runs the stand-in agent instead. Root in a template or standalone can do the same, so the stand-in plays a compromised qube. dom0's code stays unchanged.

The script `poc/cli_matrix.py` runs `qubes-vm-update --force-update` in each mode, for 4.3.26 and for the copy of the main branch. It records terminal runs with `script` and piped runs as files, and it saves the new lines of the three dom0 logs. It also writes `results/cli_stand-in_results.json`. `poc/extra_checks.sh` runs the filter and `qubes.NotifyUpdates` checks. `poc/cleanup.sh` removes the qubes and the policy file.

## Files

| Path | Content |
|---|---|
| [`captures/`](captures/) | terminal typescripts and piped stdout and stderr of each run, for 4.3.26 (`stock`) and `main` |
| [`logs/`](logs/) | setup, cleanup, the run list, the extra checks and the new dom0 log lines of each run |
| [`results/`](results/) | per-run counts, previews and the attribution check |
| [`poc/`](poc/) | the scripts above |
| [`first-run/`](first-run/) | the results of the first run and the window's details text after its escape run |

## Not covered

- The whole `qubes-dom0-update` flow.
- Output that two threads print at the same time on `main`. From the source, the re-check found that text of one qube could land under the prefix of another only if that other qube ends with a line over 8 KiB. This wasn't tested.
- The second run didn't repeat `--quiet` or the progress-value cases. Our open pull requests cover the progress values, as the [audit notes](../../docs/audits/exp-u62-2026-12-15.md) say.
- Only Fedora 44 qubes were used. Debian and other templates go through the same code in dom0.

[f06]: ../../audit/tcb/historical-qsb-gap-components.md#finding-06-low-medium--dom0-management-gui-hardening-qt-richtext-html-injection-in-qubes-backup-restore--unhandled-unicodedecodeerror-crashes-in-qubes-update-gui--qvm-template-gui
[sanitize]: https://github.com/QubesOS/qubes-core-admin-linux/blob/f2120f69f8fa906698d994c68880c48a2ee87ddd/vmupdate/agent/source/common/process_result.py#L86-L94
[dom0upd]: https://github.com/QubesOS/qubes-core-admin-linux/blob/f2120f69f8fa906698d994c68880c48a2ee87ddd/dom0-updates/qubes-dom0-update#L314-L315
[qvmrun]: https://github.com/QubesOS/qubes-core-admin-client/blob/57a4b6c6baff05217abf071452da141e5a800f33/qubesadmin/tools/qvm_run.py#L321-L326
[core-admin]: ../../audit/phase1/core-admin.md

Models used: finding and first run by Gemini 4 Neon, verification run and text by Claude Opus 5.5.

Written with AI assistance.
