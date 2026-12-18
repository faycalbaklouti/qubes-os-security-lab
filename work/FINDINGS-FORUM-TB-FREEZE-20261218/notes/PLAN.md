# Plan: publish the Tor Browser preloaded-disposable freeze audit in the tracker

Problem: a Qubes-Whonix user reported that Tor Browser 16.0.4 sometimes starts frozen in preloaded
Whonix-Workstation disposables. The finder lane didn't reproduce it (116 starts), and a second model
family confirmed that from the raw logs and with 20 more starts on an AMD machine. The tracker has no
page or proof folder for it yet; readers need the negative result, the rates, the capture kit and the
side notes in one place, with claims that match the logs.

## Options for the deliverable

1. Proof folder only, plus a three-line audit page that points into it.
   Pro: nothing duplicated. Con: the brief asks the page to keep the counts apart, describe the kit,
   carry the side notes and the untested scope; a pointer page can't do that.
2. An audit page that repeats the proof README section by section.
   Pro: complete. Con: two copies of the same detail to keep in step; long.
3. The tracker's audit-notes pattern (docs/audits/input-diversion-2026-12-18.md,
   amd-zen5-bare-metal-2026-12-17.md): the result first, a findings table (verdict, tag, where it went,
   record), short sections for the report, the rates with the four groups apart, the corrections of the
   second check, the kit (what it keeps, what it redacts), the side notes, checked and clean, not
   tested, what was audited and how; details linked into the proof README by anchor.

Choice: 3. It is the form the documentation lanes and readers of this tracker already use, and it lets
the page stay short while every number links to the record that holds it.

## Second-machine record

The verifier's 20 AMD starts back two statements on the page (0 of 20 frozen, privleapd killed in 5 of
20), but they exist only in the verifier's lane dir and in the lab-data mirror under a lane-named
folder with a host name in the file name. Options: link the mirror (puts internal names on the page),
or add a small sibling proof folder with the three raw files, two names replaced reversibly, and a
short README. Choice: the sibling folder `whonix__tor-browser__preloaded-disposable-freeze-amd-zen5`.
The finder's folder stays byte for byte as checked.

## What goes where

- Visible: result, counts table (Tor Browser, Firefox ESR and Debian apart), 95 % bounds on 69 and 30,
  conditions per hypothesis, the corrections, the kit's keep and redact rules, three tracker notes, the
  unproven workaround with its two commands, not tested.
- Linked: per-batch rows (rates.md), detector method, kit checks, gdb route, duplicate search, the
  first verdict in the mirror.
- Left out: the forum reply draft (for the user to post), lab and lane names, council history beyond
  the disclosure.

Tags: `bug:low` for the monitor-layout and tb-updater notes, proposed by this page's author; the
privleapd note belongs to the open QubesOS/qubes-issues#11264, which isn't ours. No security claim:
a freeze inside one disposable affects nothing else.

Writer: Claude Opus 5.5 (writer gate: Fable unavailable). Critique: council.py prose rounds on the
combined diff until clean.
