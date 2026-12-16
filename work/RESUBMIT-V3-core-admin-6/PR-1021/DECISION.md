# QubesOS/qubes-core-admin#1021: decision

Decision: keep the fix of the held rework, split into two commits, and shrink the test after the shape round
(pr-revision). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026.

## The PR today
Head 5a27130c on main d6f47cb4, one commit, +11 -1 in templates/libvirt/devices/block.xml and its test, code by
Claude Opus 5.5 (attribution.json). No review, no comment by a person (Codecov bot only). No issue.

## Reused code
Held rework RESUBMIT-CODE-core-admin-w2c-1021 (commit 37c4d858, tree 3fda70f6), written by Claude Fable 5.2
in lane RESUBMIT-CODE-core-admin-w2c (aws2 transcripts attempt-1 and attempt-3: "set options = dict(options",
test_617 and the commit message appear only in claude-fable-5-2 messages). The held reason is the 15 Dec
standards, not the code. The check sits where the state is decided: the required-device loop of xen.xml is the
only code between a required assignment and the libvirt config; block.xml is rendered on detach too, which is
why the PR's version had to move.

## What this lane changed
- Fix commit 471d013e (tree d00d40cb): the code author's three template lines and message, with a new subject,
  "Honor backend read-only mode for required block devices" (the "ext/block:" prefix named the wrong place;
  plan round 1).
- Tests commit 731d27ca: "tests: check required read-only block devices" (the first subject was over 61
  characters). Shape round 2 (GPT 6.3 Astra, shrink) asked to build the assignments with DeviceAssignment.new()
  and drop the fixed UUID and netvm=None from test_617; done by Claude Opus 5.5 (removals only), tests re-run.
  Tree 71e4a59a.

## Size
git diff --shortstat against the base: PR +11 -1 (2 files); held rework +56; this revision +47 (3 template
lines, 44 test lines). The test grows against the PR because the PR's 10-line test rendered block.xml alone.
Duplication: device.mode == "r" 2 places on base, 3 on head: no Python runs between a required assignment and
the config, and the two existing checks also set the read-only option the device-attach event carries.

## Proof
The published page of 14 Dec (tracker 82aa452b) ran the same fix: its installed xen.xml (sha256 aecbb127) is
v4.3.53's file plus this fix's diff, checked in this lane. A commit split and a test-only shrink don't change
what was installed, so no new lab run.

## Kind
[bug:low] (kind sweep of 14 Dec and plan round 1): the write access comes from a required assignment that
dom0's administrator made without --ro.
