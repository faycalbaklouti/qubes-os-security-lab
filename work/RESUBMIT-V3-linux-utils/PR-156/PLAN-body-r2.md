# PLAN: body r2 for QubesOS/qubes-linux-utils#156 (text only)

Author: Claude Opus 5.5 (lane RESUBMIT-V3-linux-utils, 16 Dec 2026). Code, commits, tree 04cb1399 and title unchanged.

## Why a new body
The pre-judge held the item twice:
1. Round 1: a sentence was narrowed after the prose cut ("Every template and dom0 ship zlib." became "dom0 and the
   Fedora and Debian templates already have it."). The orchestrator ruled that this is a fact correction and asked for
   a fresh prose_writer.py run from the corrected fact sheet, then one cut-only round (item -body-r2, round 1).
2. Round 2: the disclosure sentence said the AI agents "ran every test on bare-metal Qubes OS", but the Arch check ran
   in a container and the CI commands on a build host.

## Fact changes (FACTS.md)
- zlib: "installed in every template and in dom0" becomes "already installed in dom0 and in the Fedora and Debian
  templates", with the versions the proof page shows. Arch and Whonix templates were not checked, so nothing is said
  about them.
- Where the tests ran: copy runs on bare-metal Qubes OS; package builds, the Arch check and the CI commands in
  containers and on a build host. The proof page says this (README sections on builds, the probe, unit-branch/).
- Disclosure (lane-added, not writer): "... wrote the code and this text and ran the tests, with nothing checked by
  hand." Where each test ran goes in the Testing fold (plan round 1, point 1).
- Symptom: no claim that the checksum takes "most" of the CPU time (not measured); the body states what the change
  saves (plan round 1, point 4).
- Trade-off (older sender uses more CPU) visible in words only; its numbers in the Testing fold (point 2).
- Trace folds: the caption names the command (`qvm-copy-to-vm`, 512 MiB); CI stays a sentence, and the proof README
  now says where CI ran and that the logged commits have the branch commits' trees (point 3).
- Proof link: the published permalink at tracker commit 7493ef3 is used directly (the placeholder was already replaced
  once; the pipeline re-points it if the page is republished).

## Options for the text
A. Hand-edit the held body: smallest, but it is exactly what the pre-judge refused (wording no round reviewed).
B. Fresh prose_writer.py body from the corrected FACTS.md, final.diff and the three maintainer examples already used
   (ex134, ex138, ex141), then one cut-only prose round on body and title; take the cut text byte for byte, restoring
   only a required fact a cut removed. Chosen: it is what the orchestrator decided and keeps the record clean.

## Checks before requeue
- style-check --kind pr-body on the final body (0 FAIL; every WARN answered in RESPONSES.md).
- Every number in the body is on the proof page (same facts as before; no new numbers).
- Item: body_file, body_sha256, council_record (+ plan and body-r2 rounds), models.text and models.review updated;
  bundle, tree and head unchanged.
