# Plan: move QubesOS/qubes-issues#11396 to [sec:mid]

Author: Claude Opus 5.5 (writer gate; Fable 5.2 access constrained). The earlier [bug:mid] plan is PLAN.r1.md.

## Problem
The orchestrator set the tag to [sec:mid] (ORCHESTRATOR-DECISIONS.md, 16 Dec 06:41Z): a compromised client qube signs with vault keys without the `-c`/`-t`/`-h` limits the user set, shown on Qubes OS 4.3.2. The round-3 body argues [bug:mid] ("Policy already allows the client qube to use the agent, but ...") and links a proof page that says "Not a qube-isolation break", so title, body and proof page must change together (D4.9).

## What changes
1. Proof README line 8 ("Not a qube-isolation break: ...") becomes a security-grounds paragraph with the same facts: attacker, boundary, preconditions, what was shown, pointing to its Results table. Nothing else on the page changes. It goes out as a full copy of the tracker folder in proof-for-publish/ (publish_proof.py replaces the whole folder).
2. Title: only the tag changes, `[bug:mid]` -> `[sec:mid]`.
3. Body: Brief summary opens with the four grounds; the rest is the round-3 clean text.
4. Body proof link becomes PROOF_URL (the publisher fills in the new commit).

## Options for the body
A. Paste SEC-KIND-XFAM's `body_insert` paragraph on top of the round-3 body unchanged. Cheap, but it repeats the next paragraph (automatic start, unrestricted keys) and leaves the [bug:mid] sentence "Policy already allows the client qube to use the agent, but ..." in place.
B. One grounds paragraph first, written from the proof's Results table: attacker (a compromised client qube that policy allows to use the agent), what it gets (signatures from keys held in the vault without confirmation, expiry or host limit), precondition (opt-in package, Fedora-based vault with SELinux enforcing, option files, every time the service loads the keys, so every boot with automatic start), what was shown (Qubes OS 4.3.2, shipped 1.1.0: all three restricted keys signed after a vault boot, the `-t 30` key 47 s after the service started). Then the symptom sentence and the "split-ssh list looks the same" sentence, then the cause/fix paragraph as in round 3. The old "Policy already allows ..." and "With automatic startup ..." sentences go, since the grounds hold them. In Additional information the sentence "All three keys signed for the client after boot." goes (now in the grounds); the reload result stays.
C. B, and also move the client-qube fold into Actual behavior, since it is now the security observation.

Trade-offs: A has the least churn but leaves a sentence that argues the old kind. C makes Actual longer and moves a block the round-3 reader used as evidence; the six-line reproducer's Actual (key still listed, AVC line) is still the paste-able result. B changes only what the kind change needs.

## Maintainers' preference: B (evidence)
- D4.1: "an issue opens its Brief summary with" the grounds, attacker as subject, then what they control, boundary, precondition and how common, what was shown. QSB Impact sections name the attacker by role ("a malicious qube").
- D4.9: the edit that changes the tag adds the grounds and removes text that argues the other kind.
- ben-grande, 12 Dec (AGENTS.md 7d): the open PR QubesOS/qubes-app-linux-split-ssh#3 carries the explanation; the issue stays short, so no new sections or folds (against C).
- marmarek, 12 Dec: "Please priority existing issues ... Ofc this criteria does not apply to security issues": the grounds must be visible from the issue alone (user, 14 Dec, on #11412).
- Every claim in the grounds is on the proof page (Results table: "signed 47 s after the service started", three keys signed; Environment: Qubes OS 4.3.2, SELinux Enforcing, 1.1.0).
- Nobody quoted the body (DemiMarie's comment quotes nothing), so nothing must stay word for word.

## Limits
- Priority stays `mid`: opt-in package, the attacker needs a client qube that policy already lets use the agent, Fedora vaults only.
- No `@ben-grande` mention (issue already open).

## Decision after plan round 1 (Claude Opus 5.5)
Answers in /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396-sec-plan/round-1/RESPONSES.md. B, with: short attacker subject, the three observed results named one by one, no "Fedora vaults only" claim (the precondition names the tested setup, the Debian sentences say what was and wasn't tested), "`split-ssh list` doesn't show which restrictions apply", the read check named as "the read check in `start-agent`". The old symptom sentence goes. The proof page's models table is rebuilt by the pipeline from the item's `models` field. Further evidence for B: ISSUES.md §§4, 7 and Ben's review of QubesOS/qubes-core-admin#905 (no repetition).

## Choice
B. Prose round as round 4 of RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396 (`--kind issue`, GRANT-ROUND-4), with title.txt. This plan round runs as item RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11396-sec-plan round 1, because rounds 1-3 of the item are used and round 4 is reserved for the prose.
