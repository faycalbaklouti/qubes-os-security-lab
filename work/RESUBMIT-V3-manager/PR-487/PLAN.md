# PLAN: QubesOS/qubes-manager#487 (closed; keep the code, rewrite its comment and the text, split the commit)

Problem. In Qube Settings, "Configure strict reset for PCI devices" never shows a device as selected, even when it has
no-strict-reset set, and unselecting it changes nothing (QubesOS/qubes-issues#5554, reported by marmarek). The window
stores the port ids with ":" (00:1f.3) and compares them with qubesd's "_" form (00_1f.3).

State. Closed without merge by marmarta at 2026-12-15T16:11:43Z (MAINTAINER-THREAD.md): unreadable description,
incomprehensible comment, "reopen once you rewrite this". So: prepare the rewrite, queue it as pr-keep, never push to
its branch; it is applied only if the PR is reopened.

## Code: options

A. (chosen) Keep the head's code (Claude Opus 5.5, lane EXP-U14-VER-R2, transcript on aws2 with Opus 5.5 only): keep the
   port id as qubesd sends it; when the option is turned off, remove it instead of storing False (qubesd before 4.3.54
   reads any stored value as on, QubesOS/qubes-issues#11357); read a stored value with qubesd's rule (1, yes, true, on);
   remember the applied state so a second Apply in the same window works. Rewrite the one code comment marmarta called
   incomprehensible, and two test comments. The compiled code is unchanged (checked: same code objects as 54f38f00).
B. Keep the choice per device instead of per port (the 15 Dec revision of lane RESUBMIT-CODE-manager-w2). It stops a
   device that replaces another at the same port from inheriting its choice, but its own council (round 4) reproduced
   two new failures: Qube Settings no longer opens for a device-only PCI assignment that matches several devices
   (ProtocolError at window open), and two missing devices with the same label swap choices. Fixing those grows the code
   again. Rejected: worse failures than the case it fixes, and more code for a maintainer who asked for less.
C. Only the port id fix. Rejected: unselecting would store False, which this window reads back as on and qubesd 4.3.53
   applies, so the option still couldn't be turned off.

Limitation that goes into the text: the choice belongs to the port, as do the assignments this window creates; a device
that replaces another at the same port shows the old choice in the dialog, where the user can clear it.

## Commits

1. "settings: show and clear the PCI no-strict-reset option" (fix, message unchanged); 2. "tests: cover the PCI
no-strict-reset option in Qube Settings" (both tests fail on main).

## Text

New body from prose_writer.py: what breaks, cause, the change, the limitation; testing fold 3-5 sentences with the
decisive lines from the published proof (8f6adc3b). No reply on the closed PR (the queue item notes that a reply could
accompany a reopen, which only the maintainer can do).

## Decision

Option A (code kept, comment rewritten), but the shape review held the tree in rounds 2 and 3 over the same-port replacement case. Held; see HOLD.md.
