# Clarity judgement: Whonix/onion-grater#16 body (D4 draft `pr-body.md`, 57,969 chars)

Judged as a busy Whonix maintainer who has not read #15 recently. Reviewer did not write the draft.

What a maintainer needs first: what the second commit changes and why (one workstation can watch another's
onion services through `HS_DESC` once any opt-in profile is enabled), then whether apps that rely on those
events still work. The draft's first paragraph is instead a dense list of first-commit changes, so the point
of this update arrives in paragraph 2. Reorder: lead with the HS_DESC problem and fix, keep the first commit
to one sentence.

Is the point clear in two lines? No (see above). Fixed by the new opening.

Decisive verbatim lines (must be visible or in the first lines of a fold):
- before: `A: 39 HS_DESC events received` (Bisq) / `A: 32 HS_DESC events received` (OnionShare);
- after: `A: 0 HS_DESC events received` for both;
- after: `B: own UPLOADED seen: True`, `HSFETCH ... result event: RECEIVED` / `FAILED`;
- after: `B: await_publication completed after 3.5s`;
- NEWNYM: `HS_DESC RECEIVED duckduckgo...` still reaching A after the fix.
The table carries these numbers visibly; three folds carry the verbatim lines.

Trace blocks: the draft has 11 blocks (shipped run, both `--complain` runs at ~15 KB each, browse, run 1
duplicates). Each Bisq trace repeats 32 near-identical `UPLOAD`/`UPLOADED` lines of 170+ chars. This buries
the result. Keep three folds a reviewer would open (Bisq before/after, OnionShare before/after, NEWNYM), each
trimmed to the decisive lines with explicit `[... N more ...]` markers. Shipped-package run, `--complain`,
browsing, run 1, journals and unit logs stay behind one proof link; their results stay in the table.

Caveats to keep visible: the NEWNYM limit stated plainly (up to 1000 chosen addresses; filtering on the
address can't close it because Tor doesn't say which client caused a lookup); rejected descriptor uploads
look like failed lookups; not tested in Qubes-Whonix; first commit covered only indirectly; no real
Bisq/OnionShare apps (same control commands via stem); the 1 s hold was never exceeded in the run.

Stale/confusing items: the live body says "HS_DESC filtering left out as noted in #15" and "22/22 tests",
both no longer true. `<PROOF_URL>` placeholders (9 of them) become one link. The tested commit `2e04319`
was re-signed as `aecec28` with the identical tree; say that once so the SHA in the proof doesn't confuse.
Keep `Fixes #15`. Don't mention the simpler alternative. No media: this is a terminal flow; traces suffice.

No maintainer comments, reviews or quotes exist on the PR, so the whole body can be replaced.
