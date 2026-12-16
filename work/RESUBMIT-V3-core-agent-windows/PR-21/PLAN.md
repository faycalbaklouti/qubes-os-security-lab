# Plan: QubesOS/qubes-core-agent-windows#21, answer to omeg's comment of 14 Dec

Author: Claude Opus 5.5 (this lane's writer while Fable access is constrained).

## Problem

omeg replaced his 10 Dec request (open every file in an explicit editor) with a design on 14 Dec 17:14 UTC (https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649): approved handler associations stored in the Qubes registry config, built "either during QWT setup or on the first run of `vm-file-editor`" from the OS handlers with dangerous ones blocked there, immutable until a QWT update or the user changes it, a text editor for everything else, `CreateProcess` only, and support for a handler that starts children and exits. Nobody answered him. An earlier rework (lane RESUBMIT-CODE-core-agent-windows, not pushed) built the list on the first run and found that with UAC on, the Windows default, vm-file-editor runs with a Medium-integrity user token and can't create the key under `HKLM\SOFTWARE\Invisible Things Lab\Qubes Tools` (`ApproveSystemHandlers: RegCreateKeyEx failed with error 0x5: Access is denied.`; probe: `Mandatory Label\Medium Mandatory Level`, write denied; with UAC off: High, write allowed). So that variant stores nothing on a default install and opens every PDF in Notepad, which defeats the point of his change. Its live edit round trips also failed in the test harness (stock too), and its council left blocking points open.

## Options

A. Push the earlier first-run rework now (283 added lines, three commits), state the UAC limitation, and ask in the same reply. Trade-off: a large unproven revision lands before the one decision that decides where the code lives; if he picks setup, most of the build-the-list code moves to the installer and the revision is redone. More review load, the opposite of "less PRs, but more quality".
B. Ask first, in one short comment: what the first run can't do with UAC on, what each of his two places costs, and one direct question. Revise after his answer, then prove and push once. Trade-off: the security fix waits for one answer; the PR stays at its current, safe head meanwhile (every file opens in an explicit editor, so nothing runs).
C. Decide ourselves: build the list in QWT setup (a custom action in qubes-installer-qubes-os-windows-tools) without asking. Trade-off: a cross-repository change and a second PR on a guess about his preference; apps installed after QWT would open in the text editor until the next QWT update, which he may or may not want.

## Maintainers' preference, with evidence

- palainp (forum post 44428/101): quick pushes after a review leave the maintainer unsure we took enough distance; raise design questions instead of guessing (AGENTS.md rule 7e).
- omeg offered both places himself, and the choice now has a cost he hasn't seen (UAC). The decision is his.
- ben (qubes-devel msg06014): fewer, better PRs; a revision that may be thrown away after the answer is noise.

Choice: B. One comment, no code push now. Its facts: the UAC result, what setup-time building means (works with UAC on, needs an installer change, handlers installed after QWT open in the text editor until the next QWT update), the alternative of a per-user list that the first run can always write (outside the Qubes registry config he named), and one question.

## Not doing

No new code, no body edit and no commit change on #21 now: the current head is safe (no file runs), and the next revision is written once he answers. The earlier rework stays in its lane's records for that revision.

## Choice after council round 1 (16 Dec)

B, as the critic agreed (round-1/RESPONSES.md): one comment that leads with the observed first-run result with UAC on, offers QWT setup (the configuration place omeg named) and a per-user list built on first use as proposals, says new associations take effect only when the user or a QWT update changes the list, and asks one question. No code, body or commit change on #21 until he answers.
