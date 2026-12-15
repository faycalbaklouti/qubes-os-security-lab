# Plan: reply to Mike Gilbert on grub-devel (MAIL-GILBERT-GRUB)

## Problem

Mike Gilbert answered our follow-up on grub-devel (14 Dec 2026 16:40 UTC,
`<CAJ0EP43oS+o4S1LHX5SbV2Mg+ZF6dJFnEvhDCwvgRfO=0rqQ9Q@mail.gmail.com>`): "I don't think your original
series of emails ever made it to the mailing list." He is right, so list readers have test results for two
patches they can't see.

## Facts checked (14 Dec 2026, 16:49 UTC, lore.freedesktop.org/grub-devel)

- The follow-up `<179707812793...@proton.me>` (sent 12 Dec 12:22 UTC) is archived. Its headers say
  `X-Mailman-Rule-Hits: nonmember-moderation` and `X-Mailman-Approved-At: Mon, 14 Dec 2026 10:52:29 +0000`.
- The cover letter `<179706402945...@proton.me>` (12 Dec 08:27 UTC) answers "not found". Searches for the
  two patch subjects and for every mail from proton.me return only the follow-up and Gilbert's reply.
- GRUB's `CONTRIBUTING` (master `3f18b9a49`): the freedesktop list "is no longer used for code
  contributions, these are done through merge-requests".
- The boot logs are public at tracker commit `8e2ac97d51a4` (the link in the archived follow-up, HTTP 200).
- The mailed patch 1 has the same diff as a tracker file, but the mailed patch 2 (12 insertions, 9
  deletions, commit `98e38ddfa`) is not public anywhere; the tracker only has an older, larger version
  (41 insertions, 34 deletions). The two `git format-patch` files of the mailed commits are in the lab
  checkout (`orch-grub/out/`), author `faycalbaklouti <uugzozefng@proton.me>`, no `Signed-off-by`.
- Both fixes are classified non-security (`bug:low`). Since 14 Dec we send no new non-security patches.

## Options

A. Short reply: confirm, say what the archive has, link the two patches and the boot logs, and say the
   series won't be posted again unless a maintainer asks. Costs one mail; readers who want the patches
   need one click each.
B. Resend the three mails of the series. Puts the patches on the list, but it is a new non-security patch
   submission, which is stopped, and `CONTRIBUTING` says the list doesn't take code contributions.
C. Paste both diffs into the reply. Same objection as B (it is a resend in substance) and a long mail.

## Where the patch links point

1. Publish the two mailed `git format-patch` files into the existing proof folder (`patches/`) and link
   them by commit permalink. Readers get exactly the commits that were built and booted. The commit hash
   exists only after the judge publishes, so `reply.txt` carries the token `PUBLISH_SHA` in two URLs and
   the judge replaces it (the only change allowed after the council round).
2. Link the patch files already in the tracker. Rejected: patch 2 there is a different, larger patch than
   the one tested and mailed.

## What the reader needs first

Gilbert asked nothing; he stated a fact. The reply's first words confirm it. Then the state of the archive,
the three links, and the one decision (no resend unless asked), stated and not offered (T4). No recap of
the test results (they are in the archived follow-up) and no second explanation of the missing
Signed-off-by (same).

## Maintainers' preference

Option A with link target 1. Evidence: `CONTRIBUTING` in GRUB master says code contributions go through
merge requests and the list is for questions and announcements, so a re-posted series is not what the
maintainers want on the list; a short factual answer with links is ordinary list traffic. Our own rule of
14 Dec (no new non-security patches) points the same way.

## Decision

Option A, link target 1. Reply to all: To Mike Gilbert, Cc the list, the four maintainers and Aaron
Rainbolt (the Cc of our earlier mails). Not before 17:40 UTC (one hour after his mail).

## After council round 1 (14 Dec 2026, 17:15 UTC)

Round 1 on the draft: blocking, 2 points (both the missing models in the disclosure line). Decisions, each
with its evidence in round-1/RESPONSES.md:

- The disclosure line names the steps and models of this reply (user rule of 14 Dec; our reply to Jan
  Beulich of the same day has the same form).
- Recipients are those of Gilbert's mail: To Mike Gilbert, Cc the list. The five people on our earlier mails
  got the series directly on 12 Dec and are not written to again.
- No conditional offer. The reply says the series won't be posted to the list again and gives GRUB's
  CONTRIBUTING as the reason. Three critics asked for this; it departs from the lane brief.
- All three links use the commit the judge publishes (token PUBLISH_SHA), so they show one tree that has
  the patches next to the write-up. Replacing the token is the only change allowed after the last round.
