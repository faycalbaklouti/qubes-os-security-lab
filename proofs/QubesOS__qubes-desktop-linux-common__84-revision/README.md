# qubes-desktop-linux-common#84: icons stay inside the qube's icons directory

Updating a qube's app menu icons can re-tint an icon of another qube when the qube's `menu-items` feature holds an
entry with a "/". With the revision of [QubesOS/qubes-desktop-linux-common#84](https://github.com/QubesOS/qubes-desktop-linux-common/pull/84),
`qvm-appmenus` skips such entries, and the other qube's icon stays as it was.

This is hardening, not a security issue: only dom0 or a management qube can set `menu-items`
([QubesOS/qubes-issues#11324](https://github.com/QubesOS/qubes-issues/issues/11324), closed as not planned).

## What was tested

| Branch | Commit | Tree |
|---|---|---|
| main (before) | `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` | |
| revision, fix commit | `80a749c796313df839f271747d5f8f9e02eca007` | `87990ce2f8481dc0e0e76982b8ddb7911d5ecaf6` |
| revision, test commit (head) | `a0447901c0a85be9939b15f3e73370e454212d13` | `6a89d02947ed4920131035ea859f453e59931844` |

The end-to-end packages were built from commit `8be023c3a7af`, which has the same tree `6a89d029` as the head. Only
the first commit message changed after the build ([e2e/tree-of-tested-commit.txt](e2e/tree-of-tested-commit.txt)).

## Unit tests (the repository's CI job)

`python3 -m pylint qubesappmenus` and `python3 -m coverage run -m unittest -v qubesappmenus.tests`, in the
`registry.gitlab.com/qubesos/docker-images/qubesos-ci` image (Python 3.15.2), as `.gitlab-ci.yml` runs them
([ci/run.sh](ci/run.sh)).

| Arm | Result | Log |
|---|---|---|
| main | 22 tests OK, pylint 10.00/10 | [ci/ci-main.log](ci/ci-main.log) |
| fix commit alone | 22 tests OK, pylint 10.00/10 | [ci/ci-fix.log](ci/ci-fix.log) |
| head (fix and test) | 23 tests OK, pylint 10.00/10 | [ci/ci-final.log](ci/ci-final.log) |
| main code with the new test | FAILED (failures=1): the other qube's icon bytes changed | [ci/ci-base.log](ci/ci-base.log) |
| head with the fix reverted | FAILED (failures=1), same assertion | [ci/ci-reverted.log](ci/ci-reverted.log) |
| head with `os.path.basename()` instead of the skip | FAILED (failures=1): `['evince.png', 'xterm.png'] != ['evince.png']` | [ci/ci-basename.log](ci/ci-basename.log) |

## End to end on Qubes OS 4.3.2

Bare-metal Qubes OS 4.3.2 machine, Xen 4.19.6, dom0 kernel 6.18.66. Both dom0 packages of this repository were built
as RPMs from main and from the revision, with `rpmbuild` of the repository's spec file in a Fedora 41 container
([build/](build/)). They were installed in turn, with qubesd restarted each time: main, revision, main again.
Afterwards the signed 4.3.1 packages were installed again.

Two throwaway qubes from `fedora-44-xfce`: a blue one and a red one. dom0 sets the red qube's `menu-items` to
`thunar.desktop ../../<blue qube>/apps.icons/org.mozilla.firefox.desktop` and runs `qvm-appmenus --update --force` for
the red qube. Scripts: [e2e/scripts/](e2e/scripts/).

```text
[08:04:04] [main] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
[08:04:30] [revision] blue qube's icon after: sha256 df1fc4a9c848ca35 pixel(128,128)=(68, 147, 249, 255) UNCHANGED
[08:04:55] [main-again] blue qube's icon after: sha256 ea836b3c7f67cf65 pixel(128,128)=(251, 38, 38, 255) OVERWRITTEN
```

In every arm the red qube got only `thunar.png` from that list. Normal use was the same in every arm: with
`menu-items` set to `thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop` the red qube got those
three icons and menu entries, and an empty `menu-items` gave no icons. After the run `rpm -V` was clean, qubesd logged
0 tracebacks, and no test qube was left. Full log: [e2e/run.log](e2e/run.log).

Full-screen dom0 captures of Thunar on the icon folder of the blue qube, right after the update of the red qube. The
Windows qube window behind it belongs to another test.

Before (main): the blue qube's Firefox icon is red.

![dom0 screen on main: the blue qube's Firefox icon re-tinted red](e2e/shots/main-blue-icons-fullscreen.png)

After (revision): the blue qube's Firefox icon is still blue.

![dom0 screen with the revision: the blue qube's Firefox icon unchanged](e2e/shots/revision-blue-icons-fullscreen.png)

The icon files from before and after each update are in [e2e/shots/](e2e/shots/). A first run at 08:00 UTC gave the
same results, but its captures were black because the dom0 screensaver was on
([e2e/run1-black-captures.log](e2e/run1-black-captures.log)). The run above wakes the display first.

Not tested: the `release4.3` branch, which has the same code but isn't part of this PR, and the Debian packaging
(unchanged).

Written with AI assistance: an AI agent wrote this page and ran every test on it, with no manual check.

<!-- models: QubesOS/qubes-desktop-linux-common#84 -->
## Models used for each step of QubesOS/qubes-desktop-linux-common#84

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB/attribution.json: found in the 9-12 Dec expansion passes, no record ties it to a session) |
| verification | Claude Opus 5.5, lane L1-e2e-dom0 (first end-to-end proof of the old head, 12 Dec, attribution.json), anthropic/claude-opus-5-5, this lane: CI arms (main, fix, final, base, reverted, basename variant), RPM builds and the bare-metal end-to-end run of 16 Dec on tree 6a89d029 |
| code | anthropic/claude-opus-5-5, lane RESUBMIT-V3-desktop-linux-common-2, session of 16 Dec from 07:42 UTC (transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common-2/out.jsonl on aws2, all 254 assistant messages claude-opus-5-5): both commits written in this session; nothing reused from RESUBMIT-CODE-desktop-linux-common-w2 (its transcript is missing). The old head 4f674781 was written by Claude Opus 5.5 (attribution.json). |
| review | earlier reviews of the old head: Gemini 4 Carbon and Claude Opus 5.5 (two sessions) (attribution.json), openai/gpt-6.3-astra: plan round 1, patch round 2 (clean), shape round 3 (ship, tree 6a89d029) (/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-desktop-linux-common-2-PR-84), openai/gpt-6.3-astra: body prose rounds 1-3, cut-only with reader check, all clean (/srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-desktop-linux-common-2-PR-84-body) |
| text | body: claude-opus-5-5 via prose_writer.py (body-draft.md), cut by openai/gpt-6.3-astra in three rounds; issue line moved below the folds, Testing fold merged to five sentences and the disclosure sentence written by anthropic/claude-opus-5-5 (this lane), each before a cut round; commit messages and proof README: anthropic/claude-opus-5-5 (this lane) |
| kind judgement | unknown for the original [bug:low] (attribution.json lists none); kept by anthropic/claude-opus-5-5 in this lane: only dom0 or a management qube can set menu-items, so no qube boundary is crossed (qubes-issues#11324 closed as not planned) |
<!-- /models: QubesOS/qubes-desktop-linux-common#84 -->
