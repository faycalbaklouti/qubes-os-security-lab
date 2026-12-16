# Plan: answer the three pre-judge holds (RESUBMIT-V3-ISSUES-qi-2, 16 Dec)

Author: Claude Opus 5.5 (the model this lane runs on). The lane's main plan is PLAN.md (option B, issue bodies rebuilt from a fact list, each pointing to our open PR). This plan covers only the holds.

## Hold 1: QubesOS/qubes-issues#11321, the new title had no council round

Title: "Tightened firewall rules don't cut a qube's open port-range or ICMP connections [sec:mid]".
Old live title: "qubesagent/firewall.py: runtime firewall tightening compares port ranges as strings and skips portless conntrack flows [sec:mid]".

Options:
- A. Keep the new title and run one cut-only prose round (round 3, the last allowed) on title.txt and body.md together, so the title is judged on its own as a title and against the body.
- B. Revert to the live title. That needs no round, but it keeps the component prefix and the code-level wording that qubes-issues titles avoid. Maintainers set the C: label themselves, and qubes-issues titles written by users state the symptom.
- C. Write a new title. That needs a new round too and gains nothing over A.

Choice: A. The title states the symptom with no component prefix, as qubes-issues titles do, and ends with the tag already live. The body goes in unchanged (sha256 8ffd5141...). Take the round's cuts. If a cut removes the symptom or the tag, restore it and record that in RESPONSES.md. If round 3 still blocks, the item stays held with the open points (no round 4).

## Hold 2: QubesOS/qubes-issues#11366, the new title had no council round

Title: "split-gpg2 lets a client qube sign with the signing subkey without the signing prompt [sec:mid]".
Old: "split-gpg2: missing OpenPGP key-usage check allows signing with RSA [S] subkey via PKDECRYPT [sec:mid]".

Same choice as hold 1 for the same reasons: round 2 with title.txt and body.md, body unchanged (sha256 5473a08e...). "split-gpg2" stays as the product name the user sees, not as a "component:" prefix.

## Hold 3: QubesOS/qubes-issues#11364, "The same code is on main and in v4.2.2" is not shown on the proof page

The claim is true. Checked on the lab host's clone of QubesOS/qubes-core-agent-windows: origin/release4.3 is the v4.2.2 commit f79d290a. `git diff --stat v4.2.2 02d51a15 -- src/qubes-rpc-services/vm-file-editor/` is empty. vm-file-editor.c is blob 4edbd7df at both. v4.2.2 is an ancestor of main.

Options:
- A. Add the check, commands and verbatim output, as release-check.txt in the proof folder, plus one line in its README that points to it. Then change only the body's proof link to PROOF_URL, so the publisher puts in the new permalink.
- B. Drop the sentence from the body. That removes a fact readers on 4.2 need (affected releases is a required fact), and it changes text that a council round already judged clean.

Choice: A, which is what the judge asked for. No new text round, because only the URL changes. The README line is written by Claude Opus 5.5, and it says which commits it compares. The other proof files are untouched.

## Records

- Each item's models record gets one more key per step: "title_round" (GPT 6.3 Astra, from the round outputs) for 11321 and 11366, and "proof_addition" (Claude Opus 5.5) for 11364.
- council_record lists the new round directories.
- Item files are rewritten in place after the rounds, then SUMMARY.md, then STATUS.
