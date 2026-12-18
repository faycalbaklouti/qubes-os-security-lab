# arkenoi/qubes-dispvm-fetch#2: dom0 accepts only the requested file in `--file` mode (first test)

A compromised disposable could add a second file to a single-file download with SHA-256 verification. In that `--file --sha256` mode, the stock tool printed `SHA-256 verified in dom0` and wrote both files into dom0. With PR #2, dom0 rejected the transfer and wrote nothing, while a clean `--file` download and a `--git` clone still worked. The runs used real unnamed disposables on a bare-metal Qubes OS 4.3.2 dom0, on 12 Dec 2026.

The pull request is open on 18 Dec 2026, for arkenoi/qubes-dispvm-fetch#1, which links this page. The branch now has two commits: the fix and its tests. The PR description links [a later end-to-end proof of that branch](../arkenoi__qubes-dispvm-fetch__2-r2/README.md). This page tested the first PR head, `76afb786`.

## Result

| Scenario | Stock `1cb87db` | PR #2 `76afb78` |
|---|---|---|
| A compromised disposable adds `planted-extra.txt` next to `artifact.txt`, whose SHA-256 matches (`--file --sha256`) | `SHA-256 verified in dom0`, wrote both `artifact.txt` and `planted-extra.txt` (`rc=0`) | `REJECTED: unexpected archive entry in --file mode: planted-extra.txt`, 0 files written (`rc=1`) |
| Clean disposable, `--file --sha256` download | verified and extracted 1 file | verified and extracted 1 file (matching SHA-256) |
| Clean disposable, `--git` clone over smart HTTP (`git-http-backend`) | cloned the repository into dom0 | cloned and unpacked the repository into dom0 (`rc=0`) |

## Setup

- PR head tested: `76afb7860b98b67553ed4c795ea07cd170785c23`. Base: `1cb87db8c9d99a9aa984a6075c7d78198fe61e3a`.
- Bare-metal Qubes OS 4.3.2 dom0, `xen_version: 4.19.6`, kernel `6.18.64-1.qubes.fc41.x86_64`. KSM was off in dom0, and nothing here depends on timing or memory.
- dom0 packages: `qubes-core-dom0-4.3.53-1.fc41.noarch` and `python3-qubesadmin-4.3.36-1.fc41.noarch`.
- Disposables: real unnamed disposables started from throwaway `fedora-44-xfce` and `debian-13-xfce` disposable templates, with `git 2.47.3` and `git-http-backend`.

## Not covered

The throwaway qubes had no internet access, so the test skipped external HTTPS remotes. HTTP and `git-http-backend` servers in throwaway qubes exercised the rest of the path: `curl`, `git clone`, `tar`, the qrexec stream and the extraction in dom0.

## Files

- [`e2e-live-dom0.log`](e2e-live-dom0.log): the whole live run, 12 Dec 2026 from 10:05 UTC.
- [`trace-before-stock.log`](trace-before-stock.log), [`trace-after-pr2.log`](trace-after-pr2.log) and [`trace-regression.log`](trace-regression.log): the stock run, the PR run and the two regression runs.
- [`e2e-git-regression.log`](e2e-git-regression.log): the `--git` clone over smart HTTP, 12 Dec 2026 at 12:10 UTC.
- [`traces.md`](traces.md) and [`tested-paragraph.md`](tested-paragraph.md): the traces and test summary for the PR description.
- [`clarity.md`](clarity.md): the review notes on the PR description before it was posted.

<!-- models: arkenoi/qubes-dispvm-fetch#1 -->
## Models used for each step of arkenoi/qubes-dispvm-fetch#1

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (Qubes OS 4.3.2 dom0 run on the proof page) |
| fix | Gemini 4 Neon (PR #2 patch, per attribution records) |
| earlier text | Gemini 4 Neon (original body), Claude Opus 5.5 (later edits) |
| plan | Claude Opus 5.5 (this lane, 16 Dec) |
| plan critique | GPT 6.3 Astra (council round 2) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then revisions and the round-4 cut text by Claude Opus 5.5 in this lane) |
| text critique | GPT 6.3 Astra (round 1 on the body, round 3 and round 4 on title and body) |
<!-- /models: arkenoi/qubes-dispvm-fetch#1 -->

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
