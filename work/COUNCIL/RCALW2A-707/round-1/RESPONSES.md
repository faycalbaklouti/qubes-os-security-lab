# RCALW2A-707 round 1 (plan): responses

Author: Claude Opus 5.5. Valid critic: GPT 6.3 Astra; Gemini 4 Neon and Gemini 4 Carbon timed out (round
incomplete; the next round runs again with both families). Outcome codes as in the skill.

`git diff --shortstat origin/main` before (posted head 584cd300): 3 files changed, 67 insertions(+). After
(w2a-707, aed89370): 1 file changed, 2 insertions(+). The drop-in is the same blob as the posted one (ae77f016).

## Blocking

1. A different tree from main. Fixed partly: main is the R4.4 branch (version 4.4.2) and Qubes OS 4.3.2 qubes run
   4.3.48, so the packages are built from v4.3.48 with the commit cherry-picked and from v4.3.48 alone (the unmodified
   rebuild). What the test depends on is identical between v4.3.48 and main: autostart-dropins/Makefile,
   app-menu/qubes-session-autostart and qubesagent/xdg.py (git diff v4.3.48 origin/main: no change; the only
   difference in autostart-dropins/ is d06b5044's own drop-in). The changed lines are the same set on both bases.
2. Debian only. Fixed: the RPM is installed in a fedora-44-xfce clone too: the drop-in is installed, whether
   print-applet.desktop exists there is recorded, and the session's other autostart entries are unchanged.
3. Broader than control-printer-icon.sh. Fixed partly. That script skips fully persistent qubes because it rewrites
   /etc/xdg/autostart/print-applet.desktop, which persists in templates and standalones; the drop-in writes nothing,
   so it needs no such guard, and in a template or standalone with cups off the applet stops starting just as in an
   app qube. Remote printing with the local cups service off: the applet no longer starts; a user keeps it with an
   own ~/.config/autostart entry, which qubes-session-autostart uses instead of the drop-in ("files in $HOME have
   higher priority than dropins", app-menu/qubes-session-autostart). The live run adds that case (user copy, cups
   off, applet running). Job notifications from a remote CUPS server are not tested; that is the limitation.
4. "In every qube with a GUI session" overstates. Rejected with evidence: qubes-session-autostart matches NotShowIn
   against the environment names the Qubes session passes, not the dom0 desktop, and the live run on Debian 13
   showed applet.py running in an app qube with cups off (39324 kB VmRSS, t707c.log of the posted proof). The
   message already limits it to Debian templates, which have system-config-printer installed.

## Non-blocking

- SysV caller: the message says "under systemd it runs only as ExecStartPost of cups.service"; accurate, kept.
- Test description: agreed; the test goes because of its private loader and separate fixture for a two-line file.
- d06b5044 is the exact pattern, 507337f4 differs: fixed in the plan.
- Packaging: no spec line; the wildcard covers the drop-in (RPM `%config /etc/qubes/autostart/*.desktop.d/30_qubes.conf`,
  Debian `etc/qubes/autostart/*`).
- "Reverted arm": internal; public text says "an unmodified rebuild".
- RSS: fixed for FACTS.md: measured process RSS with the KSM state and package versions, no claim about total memory.
- Omit the evolution-alarm-notify comparison from the body: rejected. One clause that points the reviewer at the
  merged drop-in doing the same (C2.1) saves them a search.
- Evidence placement: FACTS.md for the prose step; no screenshot, since the applet shows nothing without print jobs.

## Decision

Option 2: the two-line drop-in only, verified live on Debian 13 (cups off and on, user autostart copy) and on
Fedora 44 (drop-in installed, entry absent or inert), with the patched build and the unmodified rebuild.
