# QubesOS/qubes-core-agent-windows#20: end-to-end test in a real Windows qube

PR head tested: `5c563688657892d5c1a22113f1dbcbfcf3779dec` (base `02d51a15`, main).

## Environment
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`, dom0 GUI daemon `qubes-gui-daemon-4.3.20`.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 (ISO sha256 `bc3f2408...0e38`, Microsoft's published hash), created with qvm-create-windows-qube, stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (r4.3 current-testing). That package is built from exactly the PR base commits (core-agent-windows `02d51a1`, windows-utils `4bc6beb`, gui-agent-windows `e32cf3a`).
- Calling qube: Fedora 44 AppVM; policy `qubes.OpenURL * <caller> <windows qube> allow`.
- PR build: `open-url.exe` built from the PR head with the EWDK (sha256 `9a23f339...`, the EWDK pinned in qubes-builderv2) in a clone of the Windows qube, using qubes-builderv2's local build script (`qubesbuilder/plugins/build_windows/scripts/local/build.ps1`, all components in dependency order, `build-all.ps1` here). The build qube had no network, so test signing ran without the RFC 3161 timestamp; nothing else differs. Commits per component: `variants.txt`.
- Install: the PR `open-url.exe` was copied over the stock file by a SYSTEM task (`swap.ps1`, `doswap.ps1`), with hashes logged before and after; stock was restored the same way.

| file | sha256 |
|---|---|
| stock `open-url.exe` (QWT 4.3.0-1) | `d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42` |
| PR `open-url.exe` | `0efddffb05f4678a15dcefa58ff86b79c0b516521aa6fa08afbaafb548836de1` |

## Test
Every request is a real `qubes.OpenURL` call from the Fedora qube: `printf '<payload>' | qrexec-client-vm <windows qube> qubes.OpenURL` (`pr20-mgmt.sh`). Afterwards the test lists the processes in the Windows qube and takes a full-screen capture of dom0 `:0` (`run-pr20.sh`, `procs.ps1`).

| request from the calling qube | stock QWT 4.3.0 | this PR |
|---|---|---|
| `https://www.qubes-os.org/` and `.../doc/` + newline | Edge opens both | Edge opens both |
| `file:///C:/Windows/System32/calc.exe` (no NUL) | ShellExecute fails, error 0x2 (unterminated buffer) | refused, exit 87 |
| same, ending in a NUL byte sent by the caller | **Calculator starts** | refused, exit 87 |
| `C:\Windows\System32\calc.exe` + NUL | **Calculator starts** | refused, exit 87 |
| `C:\Windows\System32\cmd.exe` + NUL | **cmd.exe window opens (Administrator account)** | refused, exit 87 |
| https URL + `"` + extra argument + NUL, and a URL > 4096 bytes | passed to ShellExecute | refused, exit 87 |

Note on the NUL: stock `open-url.exe` reads into `malloc(4096)` and never terminates the string. Without a NUL from the caller the path is followed by heap garbage and usually fails with "file not found"; a caller that ends its request with a NUL byte gets local programs started.

Screenshots (full dom0 screen, PNG):
- `pr20-before-stock-final/screen.png`: stock: two Calculator windows and an Administrator `cmd.exe` window from the Windows qube.
- `pr20-after-pr20-gui/screen.png`: PR: only Edge with the two https pages (the qube has no network, so Edge shows its offline page).

Regression: https URLs (with and without a trailing newline) still open the browser; qrexec services (VMShell, Filecopy) and the seamless GUI keep working throughout (the test itself uses them).

Logs: `pr20-before2/run.log` and `pr20-before-stock-final/run.log` (stock), `pr20-after-pr20-gui/run.log` (PR).

## Not covered
- Not tested on Windows 10 or Server; only Windows 11 Enterprise Evaluation.
- The binary under test is the PR `open-url.exe` copied over the stock QWT 4.3.0 install, not a full QWT installer built from the PR.

## Who did what

AI models found the bug, wrote the patch, ran the build and the tests on this page, and wrote this page. Nobody checked a step by hand. The maintainer reviewed the code on the PR.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the build and the tests on Qubes OS 4.3.2, with no manual check.

<!-- models: QubesOS/qubes-core-agent-windows#20 -->
## Models used for each step of QubesOS/qubes-core-agent-windows#20

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (AI audit of qubes-issues#11363; RESUBMIT-ATTRIB has no record of the finding session) |
| patch | Gemini 4 Carbon (first version eedc8c3, 10 Dec, RESUBMIT-ATTRIB transcript match); applying omeg's one-line suggestion into head 5c563688: not recorded |
| pre posting review | not recorded (RESUBMIT-ATTRIB) |
| maintainer review | omeg (human), changes requested 2026-12-10T17:53:43Z, approved 2026-12-10T18:49:24Z |
| build and live tests | Claude Opus 5.5 (lane L7-e2e-windows, 12 Dec, bare-metal Qubes OS 4.3.2; proof tracker 65c536021) |
| proof page text | Claude Opus 5.5 (lane L7-e2e-windows, 12 Dec); two edits on 16 Dec by Claude Opus 5.5 (this lane) |
| defect check of approved code | Claude Opus 5.5 (this lane, PLAN.md: no defect users would hit, so no FACTS-defect.md) |
| plan and facts | Claude Opus 5.5 (this lane; FACTS.md corrected for the hold on 16 Dec 11:05 UTC) |
| plan critique | GPT 6.3 Astra (council PR-20-body round 1, plan; hold fix: council PR-20-body-r2-plan round 1, plan, 16 Dec 11:0x UTC) |
| text | Claude Opus 5.5 (prose_writer.py, claude-opus-5-5, clean context, 16 Dec 11:12 UTC); cuts and reader test GPT 6.3 Astra (council PR-20-body-r2 rounds 1 and 2, prose, both clean); disclosure sentence and the two restorations after round 2 Claude Opus 5.5 (this lane) |
| title | Gemini 4 Carbon (posted 10 Dec, unchanged; prose round PR-20-body-r2 round 1 made no cut) |
| kind judgement | SEC-KIND-XFAM-QubesOS-qubes-core-agent-windows-20 (14 Dec), unchanged |
<!-- /models: QubesOS/qubes-core-agent-windows#20 -->
