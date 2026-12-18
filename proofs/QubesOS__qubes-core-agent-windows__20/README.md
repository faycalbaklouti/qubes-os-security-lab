# qubes-core-agent-windows#20: open-url.exe opens only web URLs (live test in a Windows qube)

A compromised qube can run programs in another qube that has stock Qubes Windows Tools, by sending it a request to open a URL. It needs a policy that lets it call `qubes.OpenURL` on that qube, and it controls every byte of the request. The default policy asks the user first, and the prompt shows the service and both qubes but not the URL. Only Windows qubes with the optional Qubes Windows Tools are affected. This was shown in a real Windows 11 qube on bare-metal Qubes OS 4.3.2, with a test policy that allowed the call without a prompt.

Requests that name a program and end in a NUL byte started Calculator and a command prompt whose title starts with `Administrator:`. With head `5c563688` of [the pull request](https://github.com/QubesOS/qubes-core-agent-windows/pull/20), the same requests were refused, and https URLs still opened in the browser.

[QubesOS/qubes-core-agent-windows#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20) is open on 18 December 2026. The maintainer approved the tested head `5c563688` on 10 December 2026, and the PR description links this page as its test. A rewritten commit was tested on 16 December 2026 ([record](../QubesOS__qubes-core-agent-windows__20-rewrite/README.md)), but the PR still has the approved head.

## Result

| Request | stock QWT 4.3.0 | this PR |
|---|---|---|
| 1. two https URLs + newline | Edge opens both | Edge opens both |
| 2. `file:` URL of Calculator (no NUL) | ShellExecute fails, error 0x2 (unterminated buffer) | refused, exit 87 |
| 3. same, ending in a NUL byte sent by the caller | **Calculator starts** | refused, exit 87 |
| 4. path of Calculator + NUL | **Calculator starts** | refused, exit 87 |
| 5. path of `cmd.exe` + NUL | **a cmd.exe window opens** | refused, exit 87 |
| 6. https URL + `"` + extra argument + NUL, and a URL > 4096 bytes | passed to ShellExecute | refused, exit 87 |

Requests in rows 1 to 5:

- Row 1: `https://www.qubes-os.org/` and `.../doc/` + newline
- Rows 2 and 3: `file:///C:/Windows/System32/calc.exe`
- Row 4: `C:\Windows\System32\calc.exe`
- Row 5: `C:\Windows\System32\cmd.exe`.

Note on the NUL: stock `open-url.exe` reads into `malloc(4096)` and never terminates the string. Without a NUL from the caller the path is followed by heap garbage and usually fails with "file not found". A caller that ends its request with a NUL byte gets local programs started.

Regression: https URLs still open the browser, with and without a trailing newline. VMShell, Filecopy and seamless GUI mode worked throughout the test.

Raw logs:

- Stock: [`pr20-before2/run.log`](pr20-before2/run.log) and [`pr20-before-stock-final/run.log`](pr20-before-stock-final/run.log)
- PR: [`pr20-after-pr20-gui/run.log`](pr20-after-pr20-gui/run.log)
- [`traces.md`](traces.md): the same traces as folded blocks, one per run

Stock, full dom0 screen: two Calculator windows and a `cmd.exe` window titled `Administrator: C:\Windows\System32\cmd.exe`, all from the Windows qube.

![dom0 screen with stock tools: two Calculator windows and a cmd.exe window titled Administrator, all from the Windows qube](pr20-before-stock-final/screen.png)

With the PR, full dom0 screen: only Edge, with the two https pages. The qube has no network, so Edge shows its offline page. The "Restore pages" dialog is there because the test force-stops Edge before each run ([`procs.ps1`](procs.ps1)), which Edge reports as an unexpected close.

![dom0 screen with the PR: only an Edge window of the Windows qube, showing its offline page and a Restore pages dialog](pr20-after-pr20-gui/screen.png)

The window titles show the names of the test qubes. The Windows qube's name ends in `-win`. The notifications at the top right and the other taskbar entries belong to other test qubes on the same host.

## What was tested

Tested PR head: `5c563688657892d5c1a22113f1dbcbfcf3779dec` (base `02d51a15`, main).

Every request is a real `qubes.OpenURL` call from the Fedora qube: `printf '<PAYLOAD>' | qrexec-client-vm <WINDOWS_QUBE> qubes.OpenURL` ([`pr20-mgmt.sh`](pr20-mgmt.sh)). Afterwards the test lists the processes in the Windows qube and takes a full-screen capture of dom0 `:0` ([`run-pr20.sh`](run-pr20.sh), [`procs.ps1`](procs.ps1)).

## Builds and install

`open-url.exe` was built from the PR head with the EWDK, in a clone of the Windows qube. The EWDK is the one pinned in qubes-builderv2 (sha256 `9a23f339...`). The build used the local build script of qubes-builderv2, `qubesbuilder/plugins/build_windows/scripts/local/build.ps1`, for all components in dependency order ([`build-all.ps1`](build-all.ps1)). The build qube had no network, so test signing ran without the RFC 3161 timestamp. The commits per component are in [`variants.txt`](variants.txt).

A SYSTEM task copied the PR `open-url.exe` over the stock file ([`swap.ps1`](swap.ps1), [`doswap.ps1`](doswap.ps1)), with hashes logged before and after. Stock was restored the same way.

sha256 of `open-url.exe`:

- stock (QWT 4.3.0-1): `d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42`
- PR: `0efddffb05f4678a15dcefa58ff86b79c0b516521aa6fa08afbaafb548836de1`

## Environment

- dom0: bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`, GUI daemon `qubes-gui-daemon-4.3.20`. There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457, created with qvm-create-windows-qube. The ISO has sha256 `bc3f2408...0e38`, the hash Microsoft publishes.
- Tools in the Windows qube: stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` from r4.3 current-testing. That package is built from exactly the PR base commits: core-agent-windows `02d51a1`, windows-utils `4bc6beb`, gui-agent-windows `e32cf3a`.
- Calling qube: a Fedora 44 app qube. The policy is `qubes.OpenURL * <CALLER_QUBE> <WINDOWS_QUBE> allow`, with the names of the two test qubes.

## Not covered

- Windows 10 and Server.
- A full QWT installer built from the PR. The binary under test is the PR `open-url.exe` copied over the stock QWT 4.3.0 install.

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

Models used: build and tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the build and the tests on Qubes OS 4.3.2, with no manual check.
