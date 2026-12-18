# qvm-create-windows-qube#102, first version: `install.sh` installs code from an unsigned commit after "Good signature"

A compromised or spoofed copy of the qvm-create-windows-qube repository can get a modified program into dom0 when you run its installer. The installer, `install.sh`, checks the signature of the first commit of the clone, then copies the main program from the newest commit into dom0. On bare-metal Qubes OS 4.3.2, on 12 December 2026, a clone with an unsigned commit on top of the signed history passed that check on `master`. The modified program then landed in `/usr/bin` of dom0. With the first version of the PR, the installer checked the newest commit instead, stopped, and copied nothing. The logs are the `install-*.log` files in this folder.

The pull request is [QubesOS/qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102), for [QubesOS/qubes-issues#11392](https://github.com/QubesOS/qubes-issues/issues/11392). This record tested its first head, `4f27f2907e96e6a46c096a0fbdcbe60687e79b38`, on `master` at `3da35c5dba0de1ba081d6803a5ab701513223972`. That version also cleaned up after errors: it disconnected the resources qube from its net qube and removed a temporary qrexec policy.

On 16 December the PR was replaced by `acf33b72`, which changes only the signature check, one argument in `install.sh` (tree `f339f4f9`). [The record of the revised PR](../QubesOS__qvm-create-windows-qube__102-revision/README.md) tests it with Fedora 44 and Debian 13 templates. On 18 December the PR and the issue were open.

## install.sh

`install.sh` ran as root in dom0 exactly as shipped: the base `3da35c5` has sha256 `2dad6b91...`, and the PR `4f27f29` has `d4576d3e...`.

| Run | base `3da35c5` | PR `4f27f29` |
|---|---|---|
| tampered tip: an unsigned commit on top of the signed history | **the modified program is copied to `/usr/bin` in dom0**, after "Good signature" on the first commit (Elliot Killick, 2019); exit 0 | `git verify-commit HEAD` fails, and the script stops. Nothing is copied to dom0, and the resources qube is left without a net qube. |
| unmodified tip (normal use) | not run | "Good signature" from Marek's key on `HEAD`; it installs the upstream program, exit 0 |
| `git clone` fails | exit 128, **the resources qube stays connected to the net qube** | exit 128, `netvm=''` |
| Ctrl-C after the clone | exit 130, **the resources qube stays connected to the net qube** | exit 130, `netvm=''` |

The program goes to `/usr/bin/qvm-create-windows-qube`, and the upstream program has the sha256 `edda09be...`. In the tampered run on the base, line 2 of the installed program is the marker `# E2E-L7B-TAMPERED: ...` ([install-base-tampered.log](install-base-tampered.log)). Every installed `/usr/bin/qvm-create-windows-qube` was removed right after its run, as the `SWAP.log` lines in the logs show, and every resources qube was removed.

This host has no uplink, so the environment was adapted around the unchanged script:

- `qubes-prefs default_template` is answered by a `PATH` shim with a clone of the template, because base templates are not started for tests on this shared host. Every other `qubes-prefs` call goes to the real tool ([bin/qubes-prefs](bin/qubes-prefs)).
- The repository files of the template are parked, so `dnf -y install genisoimage datefudge dash` succeeds offline. All three are installed, and dnf prints "Nothing to do".
- The net qube argument is a throwaway net qube (`provides_network=True`, no uplink). So "connected to the net qube" above means `netvm` set to that qube.
- The clone URL `https://github.com/ElliotKillick/qvm-create-windows-qube` is redirected to a local copy in the `/etc/gitconfig` of the template (`url.<x>.insteadOf`). The copy is the unmodified upstream mirror, whose tip `3da35c5` is signed by Marek's key. Or it is the same mirror plus one unsigned commit that adds a marker line to `qvm-create-windows-qube`, with the tip `239d8a0`. Or it is a missing path. The redirect stands in for a compromised or spoofed repository.
- Ctrl-C is sent as SIGINT to the process group of the script, during the step after `git clone`. `sigdfl.py` starts the script like a foreground job, so SIGINT is not ignored.

In the logs, the template clone, the net qube and the resources qube have lab names.

## qvm-create-windows-qube

The same host ran the real program as the dom0 user `user`, with the Windows 11 Enterprise Evaluation ISO in the resources qube. The base `3da35c5` has sha256 `edda09be...`, and the PR `4f27f29` has `de48bd6f...`. The command was `RESOURCES_QUBE=<resources qube> qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml <qube>`. Each run installs Windows and QWT 4.3.0 from scratch, in about 25 minutes. The test clicked "Install" on the QWT prompt "Install this device software?" for the Xen PV bus driver, on the screen of the qube.

For the error path, `post/` in the resources qube was renamed. So the `qvm-copy-to-vm <qube> post` step of the script fails right after it writes the temporary `qubes.Filecopy` policy, and the script exits through its `ERR` trap. `post/` was restored afterwards.

| Run | base `3da35c5` | PR `4f27f29` |
|---|---|---|
| an error right after the temporary policy is written | exit 1, **the policy file is left behind** | exit 1, no policy file is left: the `EXIT` trap removed it |
| Ctrl-C (SIGINT to the process group) during the optimize and telemetry steps | the step is skipped, the script continues, the policy is removed normally, and it prints "Completed successfully!" | the same: the step is skipped, and the policy is removed normally. The run later failed on a `qvm-shutdown` timeout. |

The policy file left on the base is `/etc/qubes/policy.d/25-qvm-create-windows-qube-<pid>.policy`, with a `qubes.Filecopy` rule from the resources qube to the new qube that ends in `allow` ([cw-err-base.log](cw-err-base.log), [cw-err-pr.log](cw-err-pr.log)). The Ctrl-C logs are [cw-base-sigint-1s.log](cw-base-sigint-1s.log), [cw-base-sigint-5s.log](cw-base-sigint-5s.log) and [cw-pr-sigint-1s.log](cw-pr-sigint-1s.log). The PR run failed on a `qvm-shutdown` timeout of the qube, after the policy was already gone.

Those post steps end in `|| true`, and `qvm-run` exits with a status rather than by the signal, so bash carries on after Ctrl-C there. A policy is only left behind when the interrupted or failing command is one without `|| true`, like the copy step above. That is the case that the `EXIT` trap of the PR covered. Every leftover policy file and every test qube was removed after recording.

## Environment

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, `qubes-core-dom0-4.3.53` and `qubes-windows-tools-4.3.0-1`, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`. No KSM in dom0, and nothing here depends on timing or memory.

## Not covered

- Real GitHub as the clone source, because this host has no uplink. The unmodified upstream history was served from a local mirror, with the same commits and signatures.
- The code paths of R4.0 (`/etc/qubes-rpc/policy/qubes.Filecopy`).
- `install.sh` run as the dom0 user instead of root. Both are how the `sudo`-based steps of the README work, and root was used here.

## Files

| Files | What they hold |
|---|---|
| `install-*.log` | one per `install.sh` run |
| [run-install.sh](run-install.sh), [prep-tpl.sh](prep-tpl.sh), [bin/qubes-prefs](bin/qubes-prefs), [setupnet.sh](setupnet.sh), [sigdfl.py](sigdfl.py) | the scripts of the `install.sh` runs |
| [cw-err-base.log](cw-err-base.log), [cw-err-pr.log](cw-err-pr.log) | the error path, made by [run-cw-err.sh](run-cw-err.sh) |
| `cw-*-sigint-*.log` | the Ctrl-C runs, made by [run-cw.sh](run-cw.sh) |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the traces and the test summary written for the PR description |

<!-- models: QubesOS/qubes-issues#11392 -->
## Models used for each step of QubesOS/qubes-issues#11392

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | GPT 6.3 Astra (live bare-metal proof judged security in SEC-KIND-SWEEP-20261214), Claude Opus 5.5 (SEC-KIND-XFAM, confirmed [sec:mid]); fix PR QubesOS/qvm-create-windows-qube#102 passed its pre-judge |
| review | unknown |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council), restorations and answers to the cuts by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-issues#11392 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
