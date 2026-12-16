# Plan: QubesOS/qubes-gui-daemon#197 (author: Claude Opus 5.5), revised after round 1

## Problem

With the Xen backend, dom0's `qubes-guid` asks the qube's GUI agent for a notification after nearly every message it sends, because `write_data()` queries the free ring space each time and that query requests one. The PR removes those notifications, but it brings no difference a user would notice and changes the dom0 send path for every qube.

## Options

A. Keep the head with a new message: fails test-ratio (455 test lines), carries a model of two libraries the repository has no place for.
B. Shipped files only (2 files, 50+ 7-, built here, same binary as the tested head): still a send-path change with a closed-vchan behaviour change and no user-visible gain; congestion and disconnect covered only by the model.
C. Smaller code: an early return alone keeps one notification per message; dropping the socket variant breaks the socket build. An `#ifdef` inside `write_data()` saves a few lines but needs a new hardware run, for the same gain.
D. Withdraw: one short comment, close, push nothing.

## Choice: D

Evidence of the maintainers' preference: marmarek, "This looks like excessive micro-optimization" (https://github.com/QubesOS/qubes-core-admin/pull/999); marmarta, "not worth it" for a gain under a second (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364); marmarek asks to put user-reported problems first (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html). Round 1 (GPT 6.3 Astra) and lane w2a's council (GPT 6.3 Astra, Gemini 4 Neon) chose D. Same outcome as our qubes-core-admin#1007 today.

## What the judge does

Re-read the PR right before acting: still open, head `aa2cd1409908dd4fc2906e67ff3aab35441396ef`, no comment or review by a person since the snapshot of 2026-12-16T06:16:18Z. Anything new stops the item and comes back to this lane. Otherwise post `comment.md` as one top-level comment and close the PR in the same action; change neither title nor body; push nothing.

## Text plan (comment.md)

- Leads with the decision: closing.
- One or two sentences of reason, in plain words: it removes extra notifications (one per pointer move in the test), but no user reported a problem and no CPU, latency or power difference was measured, so it isn't worth a change to the send path every qube uses.
- One link: the measurements (tracker proof page of the 12 Dec run, permalink).
- No internal names (rules, lanes, councils), no history, no harness discussion, no offer to resend.
- Last line: `Written with AI assistance (<steps and models>).`, added by me from the records.
- Written by prose_writer.py (kind reply, clean context) from FACTS.md, then one cut-only round (`--kind reply`) under item `RESUBMIT-V3-gui-daemon-3-PR-197-body`; `style-check --kind comment`.
