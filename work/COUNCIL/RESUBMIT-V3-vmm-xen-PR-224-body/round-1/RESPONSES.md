# Body round 1 (prose, cut-only) responses, author Claude Opus 5.5

Critic: GPT 6.3 Astra (cut and reader passes on body.md and title.txt). RESULT: clean, 0 open reader points. This text council runs under its own item id, as other RESUBMIT-V3 lanes do (for example RESUBMIT-V3-anaconda-PR-42-body), because council.py caps the code item at three rounds and RESUBMIT-V3-vmm-xen-PR-224 used them for plan, patch and shape.

## Cuts (all 11 taken)

Each cut was taken as written. One whitespace change after the cut: the trailing space after "for a 1 MiB ring." was removed. No fact was restored. The deleted sentence about the client init is a design note, not a required fact; DECISION.md keeps it.

## Reader answer 6 (sentences skimmed)

- "Like 0602, 0630 is absent from archlinux/PKGBUILD.in." Kept: it states the patch's scope, that the Arch VM package stays unpatched, which a reviewer would otherwise assume is covered.
- The "Written with AI assistance: ..." sentence. Kept: the disclosure always stays.

## Reader answers 5 and 7 (questions)

- Failure after only one ring is set: init_gnt_srv()'s own error path unshares what it shared and resets both orders, so close() then skips both rings; no text change.
- Normal teardown still releases both rings: the normal calls and 5 MB transfers in every arm passed through the patched close(); this is in the fold.
- Xen point release: upstream master (15 Dec) has neither change, recorded in DECISION.md; no text change.
- Which failures were reproduced: the fold names both devices and the counts.

## Title

No cuts; the reader's points about the title are answered by the body.
