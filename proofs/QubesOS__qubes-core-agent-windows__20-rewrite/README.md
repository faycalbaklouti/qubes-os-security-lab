# QubesOS/qubes-core-agent-windows#20: end-to-end test of the rewritten commit

With stock Qubes Windows Tools 4.3.0, a qube that may open URLs in a Windows qube made it start Calculator and an administrator command prompt. With this commit the Windows qube refuses those requests, and web addresses still open in Edge.

The commit tested is `ff064ef2a31b084205bca752202b890c8fb1a9e4`, on top of the main branch at `02d51a15`. Its tree is `8e31a0db68ea83db4edcb7db0c7487eb33b067a0`. The commit pushed to the PR, `ab69bc769e4fd38d1db6dc7af5ef3ff95c791422`, has the same tree. Only its commit message differs. It replaces the PR's earlier head `5c563688`, whose record is in [the earlier proof folder](../QubesOS__qubes-core-agent-windows__20/README.md).

## Environment

| | |
|---|---|
| Host | Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1` |
| Windows qube | Windows 11 Enterprise Evaluation 26H2, build 26300.9457, standalone, 4 GB, 4 vCPUs, no net qube, Qubes Windows Tools 4.3.0, Microsoft Edge 152, UAC off (as `qvm-create-windows-qube` sets it) |
| Calling qube | Fedora 44 AppVM; a policy line allows `qubes.OpenURL` from it to the Windows qube |
| Build | EWDK with qubes-builderv2's local Windows build script, Release and Debug, MSVC `/W4 /WX`: 0 warnings, 0 errors ([`build/run-build.log`](build/run-build.log)). The same build VM built `main` with 0 warnings at 11:18 UTC ([`build/main-build-summary.log`](build/main-build-summary.log)); the first step of `run-build.log`, a second `main` build, failed at once because it ran into a leftover build and isn't a result |

A SYSTEM script in the Windows qube replaced only `open-url.exe`, and put the stock file back for the third run.

| `open-url.exe` | sha256 |
|---|---|
| stock Qubes Windows Tools 4.3.0 | `d7932fa1e25a7541a1ec841e10b2bd3835becc37c4e66ca18c83adb37f3cfd42` |
| this commit, Release | `0565403a57af033b8a05dd901f37a3d894aeb94c2d6ecc7d947e34d46d9a3bcb` |

## How it was run

The test ran on a machine shared with other tests. So the scripts and raw logs use that machine's names for the two throwaway qubes, and excerpts in the PR call them `win11` and `fedora`. The name and boot ID of the host and the paths of the lab are scrubbed from the logs and scripts. [`scripts/run-pr20.sh`](scripts/run-pr20.sh) runs in dom0. First it opens https://www.qubes-os.org/ the normal way, with `qvm-open-in-vm` in the Fedora qube. Then it sends the 22 requests in [`requests/`](requests/), each with `qrexec-client-vm`. After each request it lists the processes that request started in the Windows qube and ends them. [`scripts/pr20-arms.sh`](scripts/pr20-arms.sh) ran it three times on the same qube: stock, this commit, stock again.

## Results

Exit is the exit code the calling qube got. "refused" quotes the service's log line.

| # | request (bytes) | stock QWT 4.3.0 | this commit | stock again |
|---|---|---|---|---|
| 00 | qvm-open-in-vm https://www.qubes-os.org/ (normal use) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 01 | https URL + LF (30) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 02 | http URL, no line end (19) | exit 0: Edge: example.com | exit 0: Edge: example.com | exit 0: Edge: example.com |
| 03 | ftp URL + CRLF (28) | exit 0: Edge: New tab | exit 0: Edge: New tab | exit 0: Edge: New tab |
| 04 | uppercase scheme + LF (31) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 05 | two lines, the second a local path (61) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 06 | 4096-byte https URL + LF (4097) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 07 | 4096-byte https URL + CRLF (4098) | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org | exit 0: Edge: www.qubes-os.org |
| 08 | empty request (0) | exit 87: refused: empty request | exit 87: refused: empty or oversized URL request | exit 87: refused: empty request |
| 09 | LF only (1) | exit 2: refused: ShellExecute failed failed with error 0x2: The system cannot find the file specified. | exit 87: refused: empty or oversized URL request | exit 2: refused: ShellExecute failed failed with error 0x2: The system cannot find the file specified. |
| 10 | 4097-byte https URL + LF (4098) | exit 0: Edge: www.qubes-os.org | exit 87: refused: empty or oversized URL request | exit 0: Edge: www.qubes-os.org |
| 11 | 4096-byte https URL + bare CR at EOF (4097) | exit 0: Edge: www.qubes-os.org | exit 87: refused: empty or oversized URL request | exit 0: Edge: www.qubes-os.org |
| 12 | https URL + bare CR at EOF (27) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 13 | https URL, NUL, local path (54) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 14 | https URL with a bare CR (29) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 15 | https URL + quote + extra argument + NUL (40) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 16 | https URL with a space (29) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 17 | https URL with a backslash (29) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 18 | https URL with non-ASCII bytes (28) | exit 0: Edge: www.qubes-os.org | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: Edge: www.qubes-os.org |
| 19 | file:// URL of calc.exe (36) | exit 0: CalculatorApp.exe (Calculator) | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: CalculatorApp.exe (Calculator) |
| 20 | file:// URL of calc.exe + NUL (37) | exit 0: CalculatorApp.exe (Calculator) | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: CalculatorApp.exe (Calculator) |
| 21 | local path of calc.exe + NUL (29) | exit 0: CalculatorApp.exe (Calculator) | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: CalculatorApp.exe (Calculator) |
| 22 | local path of cmd.exe + NUL (28) | exit 0: cmd.exe; WindowsTerminal.exe (Administrator: C:\Windows\System32\cmd.exe) | exit 87: refused: refusing to open: not an http(s) or ftp URL | exit 0: cmd.exe; WindowsTerminal.exe (Administrator: C:\Windows\System32\cmd.exe) |

Requests 00 to 07 behave the same in all three runs. Stock also refuses the empty request 08 and fails on 09 with error 2. Requests 10 to 22 are refused only by this commit: on stock, 19 to 22 started local programs and 10 to 18 opened Edge with whatever followed the URL. The normal call returned after 356 ms on stock, 462 ms with this commit and 289 ms on stock again (KSM off on this host). So the service still ends as soon as the caller closes its side.

The full output of each run is in the [`runs/`](runs/) folder, and [`traces.md`](traces.md) has the same runs as folds.

## Not covered

- Windows 10 and Windows Server, and a full Qubes Windows Tools installer built from this branch (only `open-url.exe` was replaced).
- These runs have no screen captures: the change has no visible part, and the process lists above are the evidence.
- A `ShellExecuteA()` failure for an allowed URL, so the `ERROR_GEN_FAILURE` fallback is checked by reading the code only. Producing that failure in a stock qube needs the browser's URL associations removed.

## Who did what

Every step was done by AI models, and nothing was checked by hand. The PR's first commit was written by another model and is replaced by the commit tested here.

<details open><summary>Model for each step</summary>

| Step | Model |
|---|---|
| Finding the bug (QubesOS/qubes-issues#11363) | not recorded |
| The PR's first commit `5c563688`, replaced here | Gemini 4 Carbon |
| Patch (tree `8e31a0db`) | Claude Opus 5.5, written on 15 Dec and written again on 16 Dec with the same tree |
| Commit message | Claude Opus 5.5 |
| Build and the three test runs on this page | Claude Opus 5.5 (15 Dec) |
| Code reviews | GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; the last review, on the tree that ships, by GPT 6.3 Astra |
| Text of this page | Claude Opus 5.5 |
| PR text | Claude Opus 5.5, shortened by GPT 6.3 Astra |

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this page, and ran the build and the tests on Qubes OS 4.3.2, with no manual check.

<!-- models: QubesOS/qubes-core-agent-windows#20 -->
## Models used for each step of QubesOS/qubes-core-agent-windows#20

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | not recorded (AI audit of qubes-issues#11363) |
| replaced first commit | Gemini 4 Carbon (5c563688, the posted head, with a tool co-author trailer) |
| patch | Claude Opus 5.5: first by lane RESUBMIT-CODE-core-agent-windows on 15 Dec (its council records name anthropic/claude-opus-5-5; no readable transcript), written again by this lane on 16 Dec 06:23 UTC (aws2 session, PI_MODEL=claude-opus-5-5, edit tool on main), commit ab69bc76, same tree 8e31a0db |
| commit message | Claude Opus 5.5 (this lane, 16 Dec) |
| build and live tests | Claude Opus 5.5 (lane RESUBMIT-CODE-core-agent-windows, 15 Dec, as its records state; raw logs and binary hashes on the proof page) |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (COUNCIL/RESUBMIT-CODE-core-agent-windows-20 rounds 1-4); last review, shape on tree 8e31a0db: GPT 6.3 Astra, ship (COUNCIL/RESUBMIT-V3-core-agent-windows-PR-20/round-1) |
| text | Claude Opus 5.5 (prose_writer.py fourth draft, claude-opus-5-5); cut-only round and reader test: GPT 6.3 Astra (body round 2 clean) |
| decision facts push proof readme | Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-core-agent-windows#20 -->
