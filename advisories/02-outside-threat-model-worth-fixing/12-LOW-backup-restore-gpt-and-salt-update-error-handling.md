# Backup restore, disk tools and Salt updates: errors that are reported as success

| | |
|---|---|
| **Severity** | LOW |
| **Why this is not a security bulletin** | These are error-handling bugs in tools the dom0 user runs. No qube gains access to anything. One item can be triggered by the untrusted restore qube, which is why review called it borderline. |
| **How it was proven** | pytest and sanitizer test harnesses around the changed code. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the second and third reviews ([`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md), [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md)). |
| **Fix** | [`qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch), [`qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch), [`qubes-linux-utils.patch`](../../patches/qubes-linux-utils.patch), [`qubes-mgmt-salt-dom0-update.patch`](../../patches/qubes-mgmt-salt-dom0-update.patch). **Newer verified successors (5 December 2026):** `tar2qfile` and the small clean-ups → commits 1–9 of [`pass2-unified/qubes-core-agent-linux-main.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-main.patch) / [`-r43`](../../patches/verified/post-saturation/pass2-unified/qubes-core-agent-linux-r43.patch) (identical `git patch-id`); Salt → [`pass2-unified/qubes-mgmt-salt-dom0-update.patch`](../../patches/verified/post-saturation/pass2-unified/qubes-mgmt-salt-dom0-update.patch) (identical); GPT repair tool → commit 2/3 of [`p5-ipc-userspace/qubes-linux-utils-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-main.patch) / [`-r43`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-linux-utils-r43.patch) (Fable + Gemini reviewed; a different patch from the older one); paranoid-restore clean-up → probably superseded by [`11317b`](../../patches/verified/core-python/11317b-qubes-core-admin-client-paranoid-restore-main.patch) (not identical; overlap not checked). |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Plain-English summary

Several helper tools say "done" when something went wrong. On a security-focused system that is worth fixing, because you may trust a restore, a disk repair or an update check that did not actually complete.

## What goes wrong

| What | Result of review |
|---|---|
| **Paranoid-mode backup restore can skip its clean-up.** If the temporary restore qube disappears, an error is raised that nothing catches, and the remaining clean-up steps do not run. | Real, and easier to trigger than first described: the untrusted restore qube can cause it. But no qube is left running, and the pipe and lock end with the command. Review suggested this one could count as inside the threat model at LOW. |
| **`tar2qfile` exits with success on a corrupt archive header.** | Real. It runs in the untrusted backup qube, and dom0 does not check that the restore was complete, which is where the real fix belongs. A truncated restore from start to finish was not shown. |
| **The GPT repair tool exits with success after a read error**, and accepts partitions whose end lies before their start. | Real. An earlier claim that validation disappears in release builds was hypothetical: no build file sets that option. |
| **The Salt dom0 updater reports a failed cache clean as success.** | The script's exit code is real. The Python part mirrors upstream Salt, which ignores that result by design. |
| **`qvm-template` checks a key file path by its text prefix** instead of its real location. | Downgraded. The path comes from repository files that only dom0 root can write. |
| **Smaller clean-ups:** a log file opened read-only, temporary files left behind on error, a user name passed through `eval`, a file name match that accepted prefixes. | No boundary is crossed. |

## Who is affected

Found in `qubes-core-admin-client` at `5b0fa85`, `qubes-core-agent-linux` at `573c5c0`, `qubes-linux-utils` at `a760ba7` and `qubes-mgmt-salt-dom0-update` at `320420b`. An earlier claim about Qubes R4.2 was never checked and has been removed.

## Fix and how it was tested

| Patch | Commit | Recorded testing |
|---|---|---|
| [`qubes-core-admin-client.patch`](../../patches/qubes-core-admin-client.patch) | `e602ba5` | Before and after runs in [`patches/core-agent-admin-client-evidence.md`](../../patches/core-agent-admin-client-evidence.md) |
| [`qubes-core-agent-linux.patch`](../../patches/qubes-core-agent-linux.patch) | `1dc2f83`, followed by the firewall commit `6de1b6a` | Same evidence file. The firewall commit is described in [its own advisory](05-LOW-qubes-firewall-stop-and-restart-ip-leak.md). |
| [`qubes-linux-utils.patch`](../../patches/qubes-linux-utils.patch) | `6541d3f` | 26 sanitizer checks pass after the fix, in [`patches/qubesdb-linux-utils-evidence.md`](../../patches/qubesdb-linux-utils-evidence.md) |
| [`qubes-mgmt-salt-dom0-update.patch`](../../patches/qubes-mgmt-salt-dom0-update.patch) | `7cf56a0` | 7 pytest cases pass after the fix, same file as the first two |

Open points from the reviews:

- `qvm-template`: the new path check silently skips a key that is a symlink pointing outside the keys directory. If you use such a setup, check with `ls -l /etc/qubes/repo-templates/keys/` in dom0.
- Salt: the patch makes the refresh step return a failure value, but all three callers ignore it, and the update check is then skipped.
- `qvm-template-repo-query`: a changed line now reads only the first line of its input.
- `qubes-linux-utils`: six findings from the audit are not patched, including a loop in `meminfo-writer` that can run past its buffer when `/proc/meminfo` is incomplete.

## Technical details

| Item | Location |
|---|---|
| Restore clean-up | `qubesadmin/backup/dispvm.py:367-380` |
| Archive header | `qubes-core-agent-linux`, `qubes-rpc/tar2qfile.c:881-899`; missing completeness check at `restore.py:1595-1616` in `qubes-core-admin-client` |
| GPT repair | `qubes-linux-utils`, `gptfixer/gpt.c:683, 706` |
| Salt cache clean | `update/dnf-cleancache`, `_modules/qubes_dom0_update.py` |

Original first-pass audit notes: [`audit/phase1/core-agent.md`](../../audit/phase1/core-agent.md), [`audit/phase1/linux-utils.md`](../../audit/phase1/linux-utils.md), [`audit/phase2/admin-salt.md`](../../audit/phase2/admin-salt.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class A2 (`0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, `0` dynamic-code sinks across 249 Python files / 91,373 LOC; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: across `qrexec` policy, U2F/CTAP, USB proxy, Split-GPG2/`gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, PDF/image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM, untrusted cross-qube inputs cannot hijack `RIP` or trigger hidden shell/delegate code execution. `elf_cfg_check.py --assert-zero-indirect-calls` verified **`0` dynamic indirect calls/jumps** across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`); `py_ast_boundary_check.py` scanned **249 Python files (`91,373` LOC)** (`0` `eval`/`exec`/`pickle`, `0` `CFUNCTYPE` callbacks); all **24 shell scripts** have **`0` `eval` calls**; and obscure-mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`) proved immunity to Shellshock/`LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=`, and Qt/GTK markup links (`22/22` `pytest` + `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) (JSON verdict: [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
  ```

