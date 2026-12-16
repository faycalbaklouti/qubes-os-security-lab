# Facts for the reopen request on QubesOS/qubes-manager#487 (one comment, 3 to 5 sentences)

Who reads it: marmarta, who closed the PR on 15 Dec with: "the description of this pull request is unreadable, the
comment inside is incomprehensible, please spend a fucking second reviewing those things before you send them in. I
am not reading this sea of slop, reopen once you rewrite this with an actual person (also this is not 'written with AI
assistance', this is clearly just 'written by an LLM')."

What the comment must say, calmly, without arguing or defending:
- The description is rewritten (it is now the PR body above) and the code comment she called incomprehensible is
  replaced; the code also changed: the strict reset choice is now kept per device, so a device added in place of a
  missing one doesn't inherit the old device's option (the old code kept it per port).
- Honest disclosure, one sentence, plainly: this rewrite is still AI-assisted, because there is no human developer
  on this side to hand it to; it was tested on a real Qubes OS 4.3.2 system and the proof page has the logs and
  screenshots.
- The revised commits can't be pushed to this branch while the PR is closed (GitHub then removes the Reopen button),
  so they are on the proof page as a patch; they get pushed here right after a reopen. No mention of force-push
  mechanics beyond that one clause.
- Ask directly: please reopen if you want to review it; if you prefer to leave it closed, that is fine too, and the
  rewrite stays on the proof page. (Accepting her decision; no pressure.)
- Links: proof page PROOF_URL (the publisher replaces it with the permalink to
  `proofs/QubesOS__qubes-manager__487-v3/README.md`), the diff PROOF_URL's `final.patch` (say "the patch on that page").
- Ending: `Written with AI assistance (code and tests by Claude Fable 5.1, text by PROSE_WRITER, reviews by GPT 6.3
  Astra and PROSE_CRITIC).`

Not in the comment: review rounds, lane names, hosts, the earlier revision history, the screensaver, model
comparison, anything about "unfair" or "sorry for the noise" beyond one plain acknowledgement.
