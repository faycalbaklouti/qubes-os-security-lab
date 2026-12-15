# JQ-VNC: judge for UNBLOCK-VNC-x11vnc-localhost-pr

Status: done. Decision: hold under rule 7g. Nothing public was done (no PR, no branch push, no comment), so
`log_action.sh` has no entry for this lane.

Record: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/held/UNBLOCK-VNC-x11vnc-localhost-pr.md`
(it supersedes `held/EXP-U10-ver-x11vnc-localhost-pr.md`).

## Why

- Priority call `[bug:low]`: defence in depth plus a closer match to the GUI domain doc. sys-gui-vnc has no NetVM by
  default. With one attached, the qube's own input firewall still drops the connection (live trace in the proof).
  Exposure needs the admin to open TCP 5900 in that firewall too, and the doc already warns that anyone who reaches
  the VNC server controls the machine. `-localhost` adds no authentication.
- No user or maintainer report about the listen address: GitHub search across qubes-issues and QubesOS PRs, ten
  VNC-related issues read in full, the review of qubes-gui-agent-linux#135, nine forum searches, seven forum threads
  and one web search for qubes-users. Details are in the held record.
- Maintainer view and proof would pass. The held record lists four text fixes (title wording, lead, a note on the
  unrelated dnf hook error in the "After" trace, signing) for whoever sends it if a user reports the problem.

## Environment

- Queue host: aws (`<lab-host>`, boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`). Claim:
  `claimed/UNBLOCK-VNC-x11vnc-localhost-pr` (mkdir succeeded, 2026-12-13 00:00 UTC).
- No clone was made (`/tmp/opencode/JQ-VNC/` was never created). The local scratch files for these records were removed
  after the copy.
- Upstream main of QubesOS/qubes-gui-agent-linux at 00:10 UTC: `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`, with the
  stock `OPTIONS_VNC` line.

## Follow-up outside this item

- `/tmp/opencode/completion-20261212/log_action.sh` hardcodes the date: its format string is
  `date -u +'2026-12-12 %H:%M UTC'`, so every entry written on 13 Dec or later is stamped 2026-12-12.

## Models

All of this lane ran on claude-opus-5-5; no step was refused or rerun on another model. No subagents were started.
