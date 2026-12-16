# QubesOS/qvm-create-windows-qube#102: end-to-end test on bare-metal Qubes OS 4.3.2

PR head tested: `4f27f2907e96e6a46c096a0fbdcbe60687e79b38`; base: `main` at `3da35c5dba0de1ba081d6803a5ab701513223972`. dom0: Qubes OS 4.3.2, Xen 4.19.6, `qubes-core-dom0-4.3.53`, `qubes-windows-tools-4.3.0-1`. No KSM in dom0.

## install.sh

Environment: bare-metal Qubes OS 4.3.2 (Xen 4.19.6, `qubes-core-dom0-4.3.53`, dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`), `install.sh` run as root in dom0 exactly as shipped (base `3da35c5` sha256 `2dad6b91...`, PR `4f27f29` sha256 `d4576d3e...`). This host has no uplink, so the run environment was adapted around the unchanged script:

- `qubes-prefs default_template` is answered by a `PATH` shim with the template clone `e2e-l7-tpl` (base templates are not started for tests on this shared host); every other `qubes-prefs` call goes to the real tool (`bin/qubes-prefs`).
- The template's repo files are parked so `dnf -y install genisoimage datefudge dash` succeeds offline (all three are installed; dnf prints "Nothing to do").
- The NetVM argument is a throwaway `e2e-l7-net` (`provides_network=True`, no uplink), so "networked" below means `netvm=e2e-l7-net`.
- The clone URL `https://github.com/ElliotKillick/qvm-create-windows-qube` is redirected in the template's `/etc/gitconfig` (`url.<x>.insteadOf`) to a local copy: the genuine upstream mirror (tip `3da35c5`, signed by Marek's key), the same mirror plus one unsigned commit that adds a marker line to `qvm-create-windows-qube` (tip `239d8a0`), or a missing path. The redirect stands in for a compromised or spoofed repository.
- Ctrl-C is sent as SIGINT to the script's process group (`sigdfl.py` starts it like a foreground job so SIGINT is not ignored), during the step after `git clone`.

| run | base `3da35c5` | PR `4f27f29` |
|---|---|---|
| tampered tip (unsigned commit on top of the signed history) | root commit "Good signature" (Elliot Killick, 2019), **tampered `qvm-create-windows-qube` copied to dom0 `/usr/bin`** (line 2: `# E2E-L7B-TAMPERED: ...`), exit 0 | `git verify-commit HEAD` fails, script stops, nothing copied to dom0, resources qube left without NetVM |
| genuine tip (regression) | | "Good signature" from Marek's key on `HEAD`, installs `/usr/bin/qvm-create-windows-qube` (sha256 `edda09be...` = upstream file), exit 0 |
| `git clone` fails (error exit) | exit 128, **resources qube left with `netvm=e2e-l7-net`** | exit 128, `netvm=''` |
| Ctrl-C after the clone | exit 130, **`netvm=e2e-l7-net`** | exit 130, `netvm=''` |

Every installed `/usr/bin/qvm-create-windows-qube` was removed right after its run (`SWAP.log` lines), and every resources qube was removed.

## qvm-create-windows-qube

Same host. The real script (base `3da35c5` sha256 `edda09be...`, PR `4f27f29` sha256 `de48bd6f...`) ran as the dom0 user `user` with the Windows 11 Enterprise Evaluation ISO in the resources qube `e2e-l7-winmgmt`: `RESOURCES_QUBE=e2e-l7-winmgmt qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml <qube>`. Each run installs Windows and QWT 4.3.0 from scratch (about 25 minutes); QWT's "Install this device software?" prompt for the Xen PV bus driver was answered with a click on "Install" on the qube's screen, as a user does.

Error path: for the run, `post/` in the resources qube was renamed, so the script's `qvm-copy-to-vm <qube> post` step (right after it writes the temporary `qubes.Filecopy` policy) fails and the script exits through its `ERR` trap. `post/` was restored afterwards.

| run | base `3da35c5` | PR `4f27f29` |
|---|---|---|
| error right after the temporary policy is written | exit 1, **`/etc/qubes/policy.d/25-qvm-create-windows-qube-<pid>.policy` left behind** (`qubes.Filecopy * e2e-l7-winmgmt e2e-l7-c102ebase allow`) | exit 1, no policy file left (the `EXIT` trap removed it) |
| Ctrl-C (SIGINT to the process group) during the optimize/telemetry steps | step skipped, script continues, policy removed normally, "Completed successfully!" (`cw-base-sigint-1s.log`, `cw-base-sigint-5s.log`) | same: step skipped, policy removed normally (`cw-pr-sigint-1s.log`; this run then failed later on a `qvm-shutdown` timeout of the qube, after the policy was already gone) |

Those post steps end in `|| true`, and `qvm-run` exits with a status rather than by the signal, so bash carries on after Ctrl-C there. A leftover policy only happens when the interrupted or failing command is one without `|| true`, like the copy step above; that is the case the PR's `EXIT` trap covers. Every leftover policy file and every test qube was removed after recording.

## Files
- `install-*.log`: one per `install.sh` run (`run-install.sh`, `prep-tpl.sh`, `bin/qubes-prefs`, `setupnet.sh`, `sigdfl.py`).
- `cw-err-base.log`, `cw-err-pr.log`: the error path (`run-cw-err.sh`); `cw-*-sigint-*.log`: the Ctrl-C runs (`run-cw.sh`).

## Not covered
- Real GitHub as the clone source (this host has no uplink; the genuine upstream history was served from a local mirror, the same commits and signatures).
- R4.0 code paths (`/etc/qubes-rpc/policy/qubes.Filecopy`).
- `install.sh` run as the dom0 user instead of root (both are how the README's `sudo`-based steps work; root was used here).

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
