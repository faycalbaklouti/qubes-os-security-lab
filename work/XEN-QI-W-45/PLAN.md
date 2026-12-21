# PLAN: XEN-QI-45-issue

New issue on QubesOS/qubes-issues: `Qube that provides a block device can crash the qube using it [bug:low]`, Minor bug report (Markdown template), no @ben-grande mention (FACTS.md decision line). Written from FACTS.md only (FACTS-45.final.md, sha256 2b844675...).

## Problem

A qube that provides a block device to another qube (for example `sys-usb` with a USB drive) can, once compromised, make the Linux kernel of the qube using that disk hit a `BUG` and panic. Linux has no fix upstream, and the RFC patches posted on 12 Dec have no reply.

## What the reader must learn first

Who can crash what, and when: a compromised qube that provides a block device can crash the Linux qube that uses the disk, after the user attached a disk from it. Then, plainly, that this is a crash and no security impact was demonstrated.

## Facts that carry the severity (low)

- The effect is a kernel panic of the one qube using the disk (Qubes sets `CONFIG_PANIC_ON_OOPS=y`). Nothing beyond the crash was shown.
- It needs a compromised backend qube and a disk the user attached from it. A qube's own disks come from dom0, which is trusted.
- Path 1 was reproduced on the shipped VM kernel `6.18.64-1.qubes.fc41`, path 2 only on a mainline 7.4-rc6 build.

## Options

- A. Full six-heading report: grounds and the user effect in Brief summary, the proof link and command names in Steps, the two `BUG` lines in Actual, the upstream status, the RFC thread and the workaround in Additional information.
- B. A short pointer: two sentences and a link to the RFC thread.
- C. A report that also walks through the two code paths (the backend state change, the ring index) in detail.

Trade-offs: B is the shape ben prefers when a Qubes PR carries the explanation (AGENTS.md 7d, 12 Dec), but there is no Qubes PR here, and the RFC thread sits on upstream lists, so the tracker needs the facts itself. C adds code names a maintainer would skip when triaging a minor crash (D1.5, W11).

Maintainers' preference: A. Fast-fixed human reports keep the six headings with short parts (issues-qubes.md s. 4: summary 33 words, Expected 6, Actual 8 plus the decisive lines). Maintainers ask for the package version on the release line (#11086). They place security-adjacent bugs plainly ("more like just a bug (at worst, a potential DoS)", #6152), and D4.2 asks us to say plainly when a bug in security code isn't a security issue.

Choice: A.

## What goes where

- Qubes OS release: R4.3 with the affected kernel packages, R4.4 development by source.
- Brief summary: the grounds (a compromised qube that provides a block device; it controls its backend state in XenStore and the shared ring; the qube using the disk crashes; the precondition and how ordinary it is; what was shown), "No security impact demonstrated", then the user effect in one sentence.
- Steps to reproduce: the proof link and the names of the commands the proof runs; no exploit steps or code.
- Expected: the qube using the disk keeps running.
- Actual: the two `BUG` lines and the kernels each was seen on.
- Additional information: upstream status with refs (mainline v7.4 87b69755cf, linux-next 20261218, stable 6.18.70 and 6.12.123), the RFC thread of 12 Dec (no reply, not sent to the Xen security team), the workaround, and how it relates to #11329.

## Left out

Source line ranges, the note on Qubes kernel patch 0004, the Xen version and KSM state, the normal-use checks with the patches (they belong to the RFC), how the test module works, how the bug was found.

## Task line for prose_writer.py

Report that a compromised qube which provides a block device, such as sys-usb with a USB drive, can crash the Linux qube using that disk, as a Minor bug report with exactly the six template headings whose Brief summary opens with who can do it, what it controls, the precondition and what was shown, then says "No security impact demonstrated", and whose Steps give only the proof link and the names of the commands the proof runs, with no exploit steps or code. End with this line: "Written with AI assistance: AI ran the tests and wrote the RFC patches, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."
