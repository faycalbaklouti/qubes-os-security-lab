# RESUBMIT-V3-app-linux-img-converter: SUMMARY

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:56Z (no compaction since). guide read: qubes-app-linux-img-converter 2026-12-16T05:56Z.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#27](https://github.com/QubesOS/qubes-app-linux-img-converter/pull/27) | rewrite (narrowed to one problem) | 1 commit 7e3cb0bd, tree 8ac32095176b412a1c5896d2249a8c20e44957f5 | 2 files 3+/3- -> 1 file 1+/1- | none in this repo; `sh -n`, shellcheck (same as main), `make install-vm`, RPM build | new live run on perf3bm: stock / patched / reverted RPMs; `proof-for-publish/QubesOS__qubes-app-linux-img-converter__mv-no-target-dir-v3/` | `JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-img-converter-PR-27.json` (pr-revision, new title) |

## What changed and why
- The old head fixed two things: `mv -fT` (an image moved into a `<file>-untrusted` directory or symlink) and `--` before file names. Plan council round 1 blocked keeping both in one PR, and I accepted that. The PR now carries only `mv -fT`, and the `--` change is a tracker note, PR-27/TRACKER-NOTE-dash.md (bug:low, not submitted, because non-security submissions are stopped). The judge may want to publish it to the tracker.
- The new title is `Don't move the image into a <file>-untrusted directory [bug:low]`, which equals the commit subject. The maintainer's own subjects have no prefix (guide section 5), as the patch council noted.
- The live run on Qubes OS 4.3.2 bare metal (KSM run=0) showed, on stock and on reverted: the user's `~/Documents/photo.png` was replaced by the unconverted image through the symlink, and with a real `-untrusted` directory the image was moved into it. On the branch: the file was unchanged and the image converted, and with a real directory mv refused and the image stayed in place. Normal conversion, re-conversion and the CLI work in all arms. Exit status 1 of the action in every arm comes from zenity, which couldn't open the display. The dialog wasn't checked visually.
- Throwaway qube e2e-rv3img-work was removed (qvm-check: non-existent). Start and end are logged in perf3bm /root/e2e/SWAP.log. No dom0 package was touched, so the dom0 LOCK was not needed.

## Councils (critic GPT 6.3 Astra each round)
- RESUBMIT-V3-app-linux-img-converter-PR-27: round 1 plan, blocking (3 points, all answered: narrowed scope, new built-package proof, one fold per run); round 2 patch, clean; round 3 shape, `ship` on tree 8ac32095.
- RESUBMIT-V3-app-linux-img-converter-PR-27-body: round 1 prose (cut-only), clean. body.md and title.txt are the round's cut files byte for byte.
- Every round has RESPONSES.md (on aws2 and in COUNCIL/ on the lab host).

## Style checks (final files)
body (`--kind pr-body`), commit message, branch (`--kind shape`) and proof README (`--kind issue`): 0 FAIL, 0 WARN each. The earlier WARNs (commit prefix, a long sentence, a long disclosure sentence, README identifier density) were fixed in the text, not argued.

## Models (from this transcript and the records)
| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (EXP-U13, attribution.json) |
| earlier verification and patch | Claude Opus 5.5 and Gemini 4 Neon (EXP-U13-ver, attribution.json); that patch is not reused |
| code (this patch), commit message, FACTS.md, proof README, e2e harness and run | Claude Opus 5.5 (this lane) |
| PR body | Claude Opus 5.5 through prose_writer.py (model=claude-opus-5-5), cut by GPT 6.3 Astra |
| reviews | Claude Opus 5.5 (judge JQ21-U13, 12 Dec); GPT 6.3 Astra (council rounds 1-3 and prose round) |
| kind judgement | Claude Opus 5.5 (JQ21-U13, bug:low), kept by this lane |

No refusal fallback answered any step in this lane.
