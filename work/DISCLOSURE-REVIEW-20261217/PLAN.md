# PLAN: disclosure review of our posted texts (17 Dec rule), round 3

Four comments name the writer of a code change but omit the model that reviewed it. The rule of 17 Dec: every change we post is reviewed by a model of another family than its writer, and the disclosure names that review.

Scope. Every PR, issue and comment by faycalbaklouti since 10 Dec: 386 AI-written posts, found with the search API, the GitHub snapshot, public pages and the action log. style-check fails 116 on the disclosure. It flagged three comments for the 17 Dec rule. A wider search found a fourth, builder-gentoo#15 c7765178269, which the checker misses because its disclosure says "change". The other 113 failures end with a bare "Written with AI assistance." or name no model. They date from 10-14 Dec.

## Correcting an incomplete disclosure
Options: edit in place, changing only the disclosure sentence; add a follow-up comment; leave it. Choice: edit in place. AGENTS.md rule 4: "Edit existing posts in place (PATCH) instead of spamming follow-ups".

## Reviewing a previously unreviewed change
Review the exact tree or patch now; a writer fixes the findings and the fix is reviewed again. None of the 50 recorded patches of 10-16 Dec was written by GPT. The writers of #21's head, of the 10 Dec revisions of gui-agent-windows#15 and #16 and core-agent-windows#20, and of the five standalone patches are unknown. So no text calls those reviews cross-family, and those items are held.

## Decisions
- Queue four comment-edits, changing only the final sentence. Writers are from the transcripts, and the review is a shape verdict of ship by GPT 6.3 Astra on the pushed tree:
  - core-admin#1000 r4951519200: written by Claude Opus 5.5; tree 4a031e18.
  - desktop-linux-manager#366 c7787897552: written by Claude Fable 5.1; tree 69378b22.
  - app-linux-split-ssh#3 c7780729994: written by Claude Opus 5.5; tree e519a7d4.
  - builder-gentoo#15 c7765178269: written by Claude Opus 5.5; tree b6937a1.
  Each new text had a clean cut-only round with no cuts and passes style-check with 0 failures. The current comment matches the posted bytes by SHA-256, nobody quoted it, and the executor checks for newer activity again.
- core-admin#1029 c7788648817: GPT 6.3 Astra reviewed the final wording, clean. Its one cut is rejected because "detach and reattach" isn't "add and remove on hotplug". The disclosure stays, since GPT 6.3 Astra also trimmed the earlier version.
- core-agent-windows#21: GPT 6.3 Astra said shrink on tree 877c3072. Blockers: documents lose their system handler; a launcher's exit ends the edit too early; a tool co-author trailer. It is held for omeg's design answer, as the rework record says, with a handoff for the revision.
- core-agent-windows#20 body: GPT 6.3 Astra said ship on the posted tree 3209f9b6. The body stays; its proof page should list this review.
- These replies report no code change, so they need nothing: core-admin#1000 r4946974610, #1029 r4947852989 and r4947856162, desktop-linux-manager#366 c7780496333, core-agent-windows#21 c7762764878 (it describes a prototype run and offers no code).
- Closed and superseded reports stay unchanged. Open revision reports still need a disclosure check. Three of them have a review of the exact tree but no recorded writer, so each is held for that reason: gui-agent-windows#15 c7593644894 and #16 c7592437477 (GPT 6.3 Astra, ship, 16 Dec) and core-agent-windows#20 r4876727423 (GPT 6.3 Astra, ship, 17 Dec). Open posts that report no change, or that point to a PR whose body names its reviews, need nothing under the 17 Dec rule. The 15 Dec comment form is a separate follow-up.

## Standalone patches: six posts, five patch sets, five blocking reviews, writers unknown
| post | patch | decisive blocker (GPT 6.3 Astra, 17 Dec) | outcome |
|---|---|---|---|
| rust-vmm/rust-vmm#221 body | 28-rust-vmm-upstream-lazy-grant-safety-v2.diff | atomic loads through read-only mappings | hold, tracker note |
| TrenchBoot/grub#49 body | 16-grub-tbdev.diff, 16b-grub-aem.diff | backport doesn't match its base | hold, tracker note |
| qubes-issues#1962 c7649654888 | split-ssh 0001-0003 | patch 1 alone breaks destination-constrained keys | hold, tracker note |
| qubes-issues#11352 c7654293522 | qubes-firewall 0001 | also blocks new connections of attached qubes | hold, tracker note |
| qubes-issues#9717 c7598595506 and c7646967587 | Stage 1 prototype 09-13 | 13 drops the privcmd default before a compatible libvchan ships | hold, tracker note |
All five are non-security. The lane brief says: "Non-security submissions are stopped (user decision, 14 Dec): for a non-security finding write a tracker note ... queue judge items only for verified security fixes and for replies we owe a maintainer."
