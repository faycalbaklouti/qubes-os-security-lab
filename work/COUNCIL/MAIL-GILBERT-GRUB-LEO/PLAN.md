# Plan: reply to Leo Sandoval (MAIL-GILBERT-GRUB, item MAIL-GILBERT-GRUB-LEO)

## Problem

Leo Sandoval, a GRUB maintainer, wrote privately on 14 Dec 2026 16:52 UTC (Cc Marta Lewandowska). He
forwarded our 12 Dec multiboot ELF patch from the old grub-devel@gnu.org list, pointed to GRUB's SECURITY
guide for next time, asked for a merge request on gitlab.freedesktop.org and noted that the gnu.org list
is deprecated. We can't open the merge request, so he needs the patches in a form a maintainer can use.

## Facts checked (14 Dec 2026, 17:28-17:31 UTC)

- lists.gnu.org grub-devel 2026-12 has msg00015, "[RFC PATCH] loader/multiboot_elfxx: reject p_filesz >
  p_memsz and wrapping segment end", dated 12 Dec 2026 04:31 UTC: the mail he forwarded.
- lore.freedesktop.org/grub-devel: the cover letter of the two-patch series (12 Dec 08:27 UTC) is "not
  found"; a search for mail from proton.me returns only the follow-up of 12 Dec 12:22 UTC (released by a
  moderator on 14 Dec 10:52 UTC) and Mike Gilbert's answer to it.
- Patch 1 of the series has the same five added lines as the forwarded mail, with a new commit message.
  Patch 2 (kern/xen/cmdline) was never on the gnu.org list.
- GRUB CONTRIBUTING (master): an account on gitlab.freedesktop.org, then a request for account
  verification, then a merge request. SECURITY: reports go encrypted to four named contacts, and an
  AI-assisted report says so and names the AI.
- We have no freedesktop GitLab account. Creating one needs a human verification step; the agents don't
  go around such steps, and the user hasn't said whether they will create one.

## Decisions already taken (by the orchestrator, in the user's absence; not open here)

- Say once, plainly, that we can't open the merge request and why; give what we can instead.
- (Reversed by the user at 18:35 UTC, see the last section.) Future GRUB security findings go to the
  contacts in SECURITY. One sentence, no further promise.
- The reply states or implies no security kind or severity for these fixes; a judge is re-judging that.
- Private reply: To Leo, Cc Marta, like his mail.

## Options for the form

A. Interleaved reply under his three points, in his order (SECURITY, merge request, old list). Each
   answer sits under the sentence it answers, the usual form on development lists, and no point is left
   without an answer. The main answer (no merge request) comes second, after one line.
B. One block in our order: no merge request, the patches, the list history, SECURITY last. The main
   answer comes first, but he has to match four statements to his three points.
C. Attach the two patch files to the mail and give no links. He gets the files without a click, but the
   mail then is a patch mail, and the tracker copy next to the test write-up is what a merge request
   would cite.

## Where the links point

The two `git format-patch` files of the mailed commits (2aaa6386e and 98e38ddfa on master 3f18b9a4954a,
author faycalbaklouti, no Signed-off-by) are in this lane's proof-for-publish folder and not public yet.
The judge publishes them into the proof folder and replaces the token PUBLISH_SHA in the three URLs with
that commit's hash. After the last council round the judge may change only this token and the reviewer
names in the model line (see below).

## Maintainers' preference

Option A with links. Evidence: Leo's own mail is a list of three separate points; GRUB's CONTRIBUTING
wants code as a merge request from a repository, so files a maintainer can `git am` serve that better
than a diff pasted into a mail; D5.1 of our description rules (one reply per comment, the answer first).

## Decision

Option A, links to the published format-patch files and the test write-up. Not before 17:52 UTC (one hour
after his mail; it is a request, not a code review).

## After council round 1 (14 Dec 2026, 18:10 UTC)

Round 1: blocking, 3 points. Decisions, each with its evidence in RESPONSES-leo-round-1.md:

- The archive sentence states only what the archive shows.
- The mail carries a "Models used:" line for the patches, the review of the finding, the boot tests and
  this mail, taken from the 12 Dec session index and the lane records. GRUB's SECURITY asks for the AI
  used. Where no record names a model the line says so.
- The request is a direct question (one of them opens the MR or applies the patches), with which patch is
  which and the consequence of the missing Signed-off-by.
- The reviewer names in the model line are those with a valid critique in a finished round. The judge may
  bring them in line with every round's SUMMARY.md before sending; that and the PUBLISH_SHA token are the
  only changes allowed after the last round.
- Not before 17:53 UTC.

## After the user's correction (14 Dec 2026, about 18:35 UTC)

The user reversed the orchestrator's decision on the SECURITY pointer: "no embargo for our findings".
Our findings are public from the start, so the reply promises no private or embargoed channel. Round 2
had been started on the earlier text and was interrupted before any critic answered; it is run again on
the corrected text.

Options for the answer under his SECURITY sentence:

1. Say nothing under that quote. Shortest, but he recommended the guide in his first sentence, and
   silence leaves him expecting private reports next time.
2. Two plain sentences: findings are public from the start (the tracker and the list), so there are no
   private reports; the contacts in SECURITY can be copied on a report, so they see it at once. He
   learns what to expect and gets the one thing the guide is for that we can give: early notice.
3. Argue for public disclosure. Not ours to argue; maintainers decide their process.

Decision: option 2. Evidence for the maintainers' side: SECURITY exists so the four contacts hear of a
problem first; a copy to them is the closest we can come to that. Everything else in the reply stays as
decided after round 1 (the series is not in the list archive, no merge request because no account, the
two format-patch files and the write-up at tracker permalinks, no Signed-off-by and why). The answer
still states no kind or severity for these two fixes.

## After council round 2 (14 Dec 2026, 19:00 UTC)

Round 2: blocking, 3 points, all on the two sentences under the SECURITY quote. Decisions, each with its
evidence in RESPONSES-leo-round-2.md:

- The copy to the contacts is a commitment, not an offer: "I'll send any future GRUB security report to
  the contacts listed in SECURITY when I publish it." All three critics chose this. It stays public
  ("when I publish it"), so it promises no private channel.
- "the tracker" is "the GitHub repository linked below"; the clause about the mailing list is gone.
- The model line lists the patches and tests, then this mail and its four critics, then what no record
  names.
- No waiting time: the queue item's not_before is empty.
- Not taken: a merge request for the first patch only, a shorter Signed-off-by sentence, a promise never
  to mail code to the freedesktop list, dropping the archive sentence.

## After council round 3 (14 Dec 2026, 19:20 UTC)

Round 3: blocking, 3 points: two on the model line, one on the list paragraph. Decisions, each with its
evidence in RESPONSES-leo-round-3.md:

- The model line is full sentences. It names the session that committed the
  multiboot patch with its new message and mailed the series, says that the four critics reviewed this
  mail (not the patches), and says what no record names: who found the two bugs and who wrote the
  five-line change.
- The list paragraph says what the section Leo linked says: the freedesktop list doesn't take code
  either. No promise about future mail.
- The request asks for the merge request only; the two patch files stay linked for either way of taking
  them. "Rebased" is "the same five lines".
- Under the SECURITY quote: "without an embargo" in place of "from the start", and "each GRUB security
  report" in place of "any future".
