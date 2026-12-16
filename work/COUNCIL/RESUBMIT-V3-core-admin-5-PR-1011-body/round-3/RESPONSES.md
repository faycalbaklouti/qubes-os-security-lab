# Responses, RESUBMIT-V3-core-admin-5-PR-1011-body round 3 (prose, cut-only)

Author: Claude Opus 5.5. Result clean, 0 open reader points. Why this round ran: the pre-judge held the item
because the round-2 body joined two pairs of fold sentences after the cut. Round 3 ran on that body as it was
(PR-1011/body-r3.md, byte for byte the held body.md).

Final text: PR-1011/body.md = cut-body-r3.md byte for byte. Every cut is taken. Nothing was restored and no word
was changed after the cut.

- Cut 1 (first paragraph reordered, "The net qube stores firewall rules by IP in QubesDB, so ..."): taken.
- Cut 2, DELETE "Halted qubes may still share an address.": taken, not restored. The same paragraph still says
  qubesd refuses only when the other qube "isn't halted", and the fold says "The clone starts once the original
  halts". The fact is still in the text.
- Cut 3 ("concurrent disposables"): taken. It's still true: the check refuses a disposable whose manually set IP
  is held by a running disposable on the same net qube.
- Cut 4 (the before and after split into two sentences, "the start fails"): taken.
- After the cuts the Testing fold has six sentences, one over the three-to-five guide. Joining two of them again
  would be the after-cut change the pre-judge held, and this was the last round. This is left to the orchestrator
  (see the item notes).
- Reader answer 6: the disclosure always stays.
- Reader answers 5 and 7 (the race, repeated refill failures, IPv6 coverage, the first qube's rules surviving):
  these are review questions. The text already states the race ("simultaneous starts can both pass"), and the
  `drop` line in the fold shows the first qube's rule surviving. No new claim was added in a cut-only round.
- Title: unchanged; it's round 1's cut-title.txt byte for byte.
