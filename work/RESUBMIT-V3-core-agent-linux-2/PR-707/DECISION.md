# QubesOS/qubes-core-agent-linux#707: decision

**Rewrite (commit layout and test written again; runtime file identical).** The posted commit 584cd300 has no recorded
author session (RESUBMIT-ATTRIB: patch unknown), so every changed line is written again in this lane by Claude Opus
5.5. It also carried a tool Co-authored-by trailer and its test in the fix commit.

Decided by Claude Opus 5.5 (this lane), 16 Dec 2026.

## Owner and the change

The launch decision is `entry_should_be_started()` in app-menu/qubes-session-autostart, which honours
`AutostartCondition` from drop-ins in /etc/qubes/autostart; the service flags come from qubes-sysinit. The fix is a
two-line drop-in for print-applet.desktop gated on /run/qubes-service/cups, the same mechanism as
org.gnome.Evolution-alarm-notify.desktop. There is one way to write it: the file is blob ae77f016, byte for byte the
posted one. No packaging change (Makefile `*.desktop` loop, globbed %files and Debian install entries).

## Tests

Commit 1 the drop-in, commit 2 the test module and its %files line. The plan round chose to keep a test (it catches a
missing or misnamed drop-in), smaller than the posted one (24 test code lines, posted 64). Three arms: the test alone
on main fails; the fix alone passes 35; the series passes 36. shellcheck clean on all.

## Proof

The runtime file and the base (main 573c5c05) are the ones the published live run used (Debian 13 qubes on bare-metal
Qubes OS 4.3.2, applet running without the drop-in, absent with it, running again with cups on), so no new live run.
New proof folder proof-for-publish/QubesOS__qubes-core-agent-linux__707-v3/ with the CI logs and a link to the live
run.

## Size

`git diff --shortstat` against main: posted 3 files changed, 67 insertions(+); final 3 files changed, 42 insertions(+).

## Council

RESUBMIT-V3-core-agent-linux-2-PR-707: round 1 plan (GPT 6.3 Astra, chose B), round 2 patch (message and test
changes), round 3 shape on tree 39816272 (GPT 6.3 Astra: ship, clean). Body: RESUBMIT-V3-core-agent-linux-2-PR-707-body.

## Title

Unchanged: `Start the printer applet only if the cups service is enabled [perf:low]`.
