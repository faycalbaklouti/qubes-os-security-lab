# RESUBMIT-ISSUES-qi-6-11396, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. Valid critiques: Gemini 4 Carbon and GPT 6.3 Astra (Gemini 4 Neon failed after 108 s).

## ai-gateway/gemini/gemini-4-carbon

- B1, grounds fail the checker ("what they control"), flags and parentheticals in sentence 1: accepted. Sentence 1: "A compromised client qube with access to a split-ssh agent can sign with keys held in another qube, the vault, without the restrictions the user set for them." (QSB-095 form, "a qube with access to"); no flags or parentheticals. The checker passes.
- B2, `PROOF_URL` placeholder and PR #3's stale link: partly accepted. The lane has no push rights, and the queue format of 14 Dec prescribes `PROOF_URL` for a link the publisher fills in, so the placeholder stays. The README fix is prepared in proof-for-publish/tracker-fix (one changed paragraph, DIFF.txt). The queue item says: publish the README fix, put its commit in `PROOF_URL`, repoint PR #3's proof link to the same commit and apply its held retitle in the same pass, and supersede SEC-KIND-XFAM-QubesOS-qubes-issues-11396 (its inserted paragraph would duplicate this body).
- B3, release line W11, numbered steps, Expected comparison, Actual second paragraph: accepted. Release line with one code span; two numbered steps (the vault, then the six commands as run); Expected "After 30 seconds, `split-ssh list work` prints `The agent has no identities.`"; Actual keeps only the outcome of the six commands and the AVC line; the boot-run claims are in the grounds and the fold.
- B4, 47 s vs "45 s later" in the fold: answered. The fold is verbatim; "45 s later" is the heading the run script printed for its planned wait, while the lines below it show "active since 10:52:25" and the client signing at 10:53:12. The grounds sentence names its reference point ("47 seconds after the agent service started"), which matches those timestamps and the proof README's table.
- B5, trailer: accepted.
- NB mechanism and reload into Additional information, possessives: accepted. Brief summary is the four grounds and the user-visible symptom; the SELinux mechanism (with a permalink to `start-agent` line 44 at b7082e9) and the reload behaviour are in Additional information; no "the script's" or "A client qube's".
- NB "a one-line fix": accepted ("Proposed fix, with its end-to-end test").
- NB title length: answered in NOTES.md (title kept apart from the tag).

## openai/gpt-6.3-astra

- B1, the PR's proof link: accepted, see Carbon B2.
- B2, "the client is already allowed to use the key" concedes too much: accepted. The body doesn't say it, and the README fix now reads "A compromised client qube that the policy lets use the agent can sign with these keys without the restrictions the user configured for them. The policy only gives the client access to the agent, and the vault still has to enforce the restrictions of each key."
- NB sentence 1 delays the action: accepted in the QSB form above.
- NB 47 s reference point: accepted ("after the agent service started").
- NB "how rare": accepted ("qubes-split-ssh isn't installed by default").
- NB "`split-ssh list` looks the same": accepted ("doesn't show which restrictions apply").
- NB Debian: accepted ("I tested Debian 13 only in a container without SELinux, where the options took effect.").
- NB separate runs, PID mismatch in PR #3: accepted for the issue (Actual uses the AVC of the six-command run, PID 895, inode 96; the fold is the boot run). The PR #3 excerpt mismatch is recorded as a follow-up in SUMMARY.md for the PR's writer.
- NB D4 actor: accepted ("SELinux denies the read test that the service runs on each option file ... The script then loads the key without its options instead of stopping."); no claim about how PR #3 will handle unreadable files.
- NB disclosure and edit checks: accepted; the queue item asks the judge to compare both live bodies before applying.

Decision: D1a, D2a with the joint application, D3a, D4. Title: `[bug:mid]` -> `[sec:mid]`, rest unchanged.
