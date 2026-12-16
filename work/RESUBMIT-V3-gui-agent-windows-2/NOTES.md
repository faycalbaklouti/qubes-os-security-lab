# RESUBMIT-V3-gui-agent-windows-2: lane notes

Lane host aws2. Model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, `PI_MODEL=claude-opus-5-5`); the writer gate found Fable unavailable at 2026-12-16T07:09:47Z (`family.note`).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T07:11Z
guide read: qubes-gui-agent-windows (references/repos/qubes-gui-agent-windows.md) 2026-12-16T07:11Z

## Inputs
- GitHub snapshot taken 2026-12-16T06:16:18Z: QubesOS__qubes-gui-agent-windows__16.json and .diff.
- RESUBMIT-ATTRIB/attribution.json entry for #16 (DEEP-ATTRIB): finding and first verification Gemini 4 Neon (2 Dec lanes, document evidence); first patch bf24f56ad4 (check in `SynthesizeKeycode()`) by Claude Opus 5.5 (Lane S7, 4 Dec, transcript evidence); the commit made on 10 Dec in a Gemini 4 Carbon orchestrator session; the revision dc8ae589 (check moved to `HandleKeypress()`) has no record of its writer.
- Earlier rework RESUBMIT-CODE-gui-agent-windows (15 Dec, Claude Opus 5.5 by its own notes): decision keep, FACTS.md, council round 1 (plan) and round 2 (shape, all ship), a three-arm Wine harness on aws3 and a proof folder that was never published (the tracker has no proofs/QubesOS__qubes-gui-agent-windows__16). Its round-2 RESPONSES.md still holds `ASTRA-RESPONSES-PLACEHOLDER` and `NEON-RESPONSES-PLACEHOLDER`, its DECISION.md `SHAPE-ROUND-PLACEHOLDER`, and nothing was queued. Its transcript is not on aws2 (`/srv/lanes/RESUBMIT-CODE-gui-agent-windows` doesn't exist), so its code and its proof run count as unverified: this lane writes the code again and re-runs the harness.
- docs/submissions.md row 87 (#16, bug:low). JUDGE-QUEUE: only CT-20261214-QubesOS-qubes-gui-agent-windows-16 (our CI comment of 14 Dec, done). No duplicate.

## Upstream and thread state
- master `e32cf3a072f760793d6d1440830a6216ca95faf8` ("version 4.2.3"), fetched with git 2026-12-16 07:12 UTC. PR head `dc8ae589b996051196587172613a72ddc943ce24`, tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, one commit, signed (`%G?` E here, no key), `git diff --shortstat`: 1 file changed, 6 insertions(+).
- omeg CHANGES_REQUESTED 2026-12-10T16:11:00Z: "Input source is gui daemon, so the impact is limited. As defense in depth it's a good catch. The check should be in `HandleKeypress()` though to eliminate any other processing in case of invalid key code." Our revision 16:13 and comment 16:14; omeg APPROVED 16:19:48Z with no text. After that only our CI comment (14 Dec 04:42). No reply is owed: nobody has asked for anything since the approval.

## Rewrite in this session (2026-12-16 07:13 UTC)
- Clean worktree of e32cf3a0 (branch v3-pr16), written with the edit tool from the bug and omeg's review: in `HandleKeypress()`, right after `VchanReceiveBuffer()`, `if (keyMsg.keycode >= ARRAYSIZE(g_KeycodeToScancode))` logs `ignoring invalid keycode 0x%x` with `LogWarning()` and returns `ERROR_SUCCESS`, as `HandleConfigure()` and `HandleServerData()` do for bad input.
- Result: tree `28c40f8126bcf6c951ca34147380ec7ff86e199d`, identical to the PR head (`git diff --cached pr16` empty). Shortstat 1 file, +6. LF kept; `git diff --check` clean.
- Duplication count (C3.7): `keycode >= ARRAYSIZE`: 0 places on base, 1 on head. No second check in `SynthesizeKeycode()`, whose only caller is `HandleKeypress()`.

## Progress (16 Dec, UTC)
- 07:17 Wine harness, three arms, re-run on aws2 from this lane (podman, Debian trixie, Wine 10.0): results equal those of 15 Dec (master and reverted: 0x100 sends scancode 0x58, 0x41414141 access violation; head: both ignored with the warning; 0x26 and 0xff the same in all arms).
- 07:20 Council plan round 1 (GPT 6.3 Astra): 3 blocking points, answered in round-1/RESPONSES.md. Main point accepted: EWDK build and a live run added.
- 07:26 EWDK Release builds on the lab's build VM in C:\rv3gaw2, with a private artifacts copy (C:\rc untouched): master 6abf9860, PR b72b064c, 0 warnings and 0 errors each. C:\rv3gaw2 removed at 07:46.
- 07:25-07:46 perf3bm: throwaway qube e2e-rv3gaw2-win (clone of e2e-u33f-win-snap, 3072 MB, no netvm), test qubes-guid (L7's build, sha256 21e143da, hook sends F12 as 0x41414141) from /tmp. Two passes of three arms (stock, pr16, master). The first pass had no screenshots (no scrot on the host), and the second used PIL ImageGrab. Results were identical in both passes: stock and master crash at offset ...6DD9 and restart within about 1 s; the PR ignores the key and the same agent keeps running; the Notepad text is the same in all arms. Qube removed, /tmp cleaned, SWAP.log START 07:25:41 and END 07:46:03. KSM run=0.
- Harness slip: a cleanup command over ssh used pgrep -f with a pattern that matched its own shell, which it then killed; rerun from a script file with a bracketed pattern. No effect on anything else.
- Correction found by the live run: on stock the same GUI daemon window got the keys typed after the agent restarted, so "the GUI connection drops" (old FACTS and the first commit-message draft) was cut.
- 07:47 Shape round 2 (GPT 6.3 Astra): ship, 0 blocking, tree 28c40f81. One wording point accepted (no claim about which key 256 presses).
- 07:5x prose_writer (claude-opus-5-5): commit message and body. Trace placeholders replaced by the verbatim log lines, and the disclosure sentence added (both mine, recorded in the prose round's RESPONSES.md).

## Resume 16 Dec (pr-body-edit hold)
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-16T10:02Z
