# RESUBMIT-V3-core-agent-linux-2-PR-707 round 1 (plan): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (GPT 6.3 Astra, blocks submission, 3 blocking
points). The critic chose B.

## BLOCKING

1. A drops a test that checks the installed drop-in, not only the parser. **Accepted: option B.** The test is
   written again in this lane, shorter, in its own commit after the fix, with its RPM %files line (as #680 did). It
   installs the drop-ins with the Makefile, merges the one for `print-applet.desktop` and checks the startup decision
   with and without the service flag, so a missing or misnamed drop-in fails it. `qubesagent/test_xdg.py` tests
   `qubesagent.xdg` alone and has no fixture for qubes-session-autostart, so a separate module is needed. Three arms
   are recorded: test fails on main (fix reverted), passes on the series.
2. The old Debian run as proof of the revision. **Partly accepted.** The runtime change is the same file, byte for
   byte (blob ae77f016, the posted one), on the same base: main is still 573c5c05, the base the posted PR and its
   live run used, and the packaging lines that install drop-ins (`autostart-dropins/Makefile` glob,
   `*.desktop.d/30_qubes.conf` in the RPM spec, the Debian install file) are unchanged. So the published live run
   (Debian 13 qubes on bare-metal Qubes OS 4.3.2, built `.deb`, applet running without the drop-in, absent with it,
   running again with the cups service on) is the run of this runtime change, and I state its scope as it was. A
   Fedora run is not added: Fedora templates don't install system-config-printer, and the drop-in only adds a
   condition for an entry that isn't there. `./run-tests` and the guide's shellcheck line run on main and on each
   commit of the series.
3. Proof link and one fold for all runs. **Accepted.** Bold Testing and verification fold with the package versions,
   results, limits and the proof link; then one plain fold per run (before, after, cups on) with the command, its
   decisive output and exit status, and one with the unit results.

## NON-BLOCKING

- Drop-in in the existing mechanism, packaging globs: checked (Makefile `for f in *.desktop`, spec line
  `%config /etc/qubes/autostart/*.desktop.d/30_qubes.conf`, Debian install file carries the directory).
- Test purpose wording, size by need: taken.
- Sentence 1 scope ("in Debian qubes with system-config-printer installed"), the systemd wording, RSS with its
  context: taken into FACTS.md; RSS and KSM state stay on the proof page.
- Title, no issue line, disclosure: kept; no issue links to this PR (snapshot `closingIssuesReferences` empty).

## Decision

B: fix commit (the drop-in) then a test commit (test module and its %files line). Text option 1 with folds per run.
