# Plan: the reply on QubesOS/qubes-core-admin#1029 to marmarek and ben-grande

Written 16 Dec 2026 by Claude Fable 5.1. Replaces the held item RESUBMIT-V3-core-admin-PR-1029-reply-ben (its text asked ben to choose between a xen-devel report and a qubes-vmm-xen patch, which marmarek's 15:27 UTC comment and the user's 17:34 UTC comment have since decided).

## What the reply answers

marmarek, 15:27 UTC: "I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too)." ben-grande, 13:54 UTC: "The real fix belongs in libxl and the stubdomain. Interested in doing that?" The user already told marmarek (17:34 UTC) that upstream needs a DCO sign-off we cannot give and that the agent drafts the patches for someone else to sign off, so the reply does not repeat that.

## Options

A. One comment of a few sentences: the two PRs (linked), what each changes, how they were tested in one sentence, that #1029 can close once they land, and one question: keep #1029's refusal until then, or close it now. (chosen: it is what the brief asks for and what marmarek needs to act)
B. Two comments, one per maintainer. Rejected: one thread, one decision; ben's two inline requests concern code this fix replaces, which the comment says in one clause.
C. Also raise the DHCP gateway follow-up (a qrexec push like `qubes.SetAudioVM`). Rejected for this comment: it is a design question for after the two PRs are reviewed; the stubdom PR body states the behaviour, which is where a reviewer looks for it.

## Shape

Decision first (the proper fix exists, two PRs), then the one-sentence test summary, then the question. No bullet list, no headings. Ends with `Written with AI assistance (<steps and models>).`
