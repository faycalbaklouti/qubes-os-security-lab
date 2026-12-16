# PLAN: hold fix for RESUBMIT-V3-desktop-linux-xfce4-PR-39 (body only)

Author: Claude Opus 5.5. Code, commits and tree (838f32e1) are unchanged; only body.md changes. The title is unchanged.

## The judge's two points

1. body.md still has the literal `PROOF_URL` in "Full logs, screenshots and scripts: PROOF_URL".
2. The disclosure sentence doesn't say what was checked by hand.

## Change 1: proof link

Options:
- A. Put the proof README permalink at tracker commit 135db2a4 in place of `PROOF_URL`:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/QubesOS__qubes-desktop-linux-xfce4__ctrl-alt-l-lock/README.md
- B. Leave `PROOF_URL` for the publisher.

Choice: A, as the judge asked. That commit exists in the tracker, holds the README, e2e.log, traces.md, scripts and screens, and already has the "Models used for each step" table. The two screenshots in the fold already point at the same commit, so all links in the body name one tracker state. Every claim in the fold (libxfce4ui 4.18.6, nested 4.3.2 lab, stock/main/fix results, Ctrl+Alt+Delete, kept custom binding, rerun no-op, untested Xfce-in-a-qube and release4.3/df3423e) is on that page.

## Change 2: disclosure sentence

Current: "Written with AI assistance: AI traced the cause of the reported bug, wrote the patch and this text, and ran the tests above."

New: "Written with AI assistance: A user reported the bug, and AI agents traced its cause, wrote the patch and this text, and ran the tests on a nested Qubes OS 4.3.2 system, with nothing checked by hand."

Why this is true: the bug was reported by a user in QubesOS/qubes-issues#10688. Lane IF9 (Claude Opus 5.5) traced the cause and ran the end-to-end run with the script `scripts/e2e-10688.sh` on a nested lab. This lane (Claude Opus 5.5) wrote the commit again and the text. No person ran or checked a step by hand. The sentence names no models, because style-check fails model names there; the proof page lists them. The wording follows the form other reworked bodies already use ("..., with nothing checked by hand").

Option rejected: naming the user's manual checks. There were none on record, so claiming any would be false.

## Then

One cut-only prose round (`council.py --kind prose`, council item `RESUBMIT-V3-desktop-linux-xfce4-PR-39-body`) on the new body. RESPONSES.md records the sentence the round-1 author deleted after its cut ("The logout entry came from a Fedora patch to libxfce4ui 4.12.1, not upstream."), stays deleted, and lists any word changed after the new cut. style-check --kind pr-body must give 0 FAIL. Then update the queue item in place: notes without "replace PROOF_URL", `proof_placeholders_replaced` recorded, council_record unchanged (same two dirs), review list adds this round.
