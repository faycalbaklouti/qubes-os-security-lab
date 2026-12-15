# Responses to council round 6 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Only GPT 6.3 Astra gave a valid review (3 blocking). Gemini 4 Neon and Gemini 4 Carbon both timed out after 900 s, so the round is incomplete and counts as not done for them. Round 7 runs the same check again on the revised texts with a smaller context (the artifacts, CLAIMS.md, the README, sources.md, the owner's steer, @ryrona2's comment and the issue body; PLAN.md, the original comment and the round-5 responses dropped), since nine context files were the likely reason for the timeouts.

## GPT 6.3 Astra

Blocking
1. Comment: "spotted AVX2 and OpenSSL SHA-512 work in the other qube in 20 of 20 windows per run" reads as twenty detections, but only ten windows held work. Accepted; the round-4 sentence is back: "An observing qube then told the other qube's busy windows from idle ones in 20 of 20 windows per run, with no false positives, both for AVX2 loops and for OpenSSL SHA-512." Fold L's legend says half the windows held work.
2. Reply: "with a sender that stayed busy between bits" names the wrong time. Accepted: "with a sender that stayed busy during each 0 bit", which matches the README's column ("Sender stays runnable for a 0") and the fold legend.
3. Reply: "even without that qube's help" goes past a controlled workload. Accepted: "A qube could also tell when another qube on that core was running AVX2 or OpenSSL SHA-512 work and when it was idle." The sentence now says only what the passive runs showed.

Non-blocking
4. Keep the in-place edit and one reply, with the change note only in the reply. Agreed; the comment has no editing-diary wording.
5. Cut "Whether `performance` looks like a fix depends on how the receiver reads its clock". Accepted; the table's two receiver columns show it.
6. "Both qubes ran cooperating code, so this is a cooperative covert channel" repeats itself. Accepted: "The Qubes OS documentation says Qubes OS can't prevent cooperative covert channels like this one." The untested-case sentence stays.
7. "with PKRU enabled" says more than the register shows. Accepted: "This held with PKRU state enabled in the observing qube's XCR0." Fold L shows xcr0=0x2e7 in all 18 receiver logs of the eager-off boots.
8. Lock hardening: no change. Kept as is.
9. Reply: "I've replaced my comment above with a shorter one. Its main changes are that" makes the revision the subject. Accepted: "I corrected [my comment above](…): the HWP `performance` preset doesn't close the CPU clock channel after all, and I can't separate the lock-hardening cost I gave from differences between boots." The apology stays as one short sentence before it.
10. "This issue proposes walling off ... which completes the reasoning" presents the owner's rationale as settled, and "the two channels my comment found need no bug" gives the comment agency. Accepted in the first person, as the owner's steer says "It makes sense to me": "I'd wall off CPU features that qubes share when they're risky for side channels, for the same reason Qubes OS keeps `smt=off` by default. Microcode updates are the better fix for actual CPU bugs, but neither channel in my comment needs one." The two mechanisms follow, one sentence each; nothing about other operating systems.
11. "Eager switching stopped both" is ambiguous after two channels were named. Accepted: "Eager switching removed the FPU signal, at no measurable cost on that Xeon."
12. The E-core sentence put the inference before its reason. Accepted: "Your laptop also has E-cores. The E-cores in one cluster share an L2 cache, and `smt=off` doesn't separate them, so they're probably another risk area." The two chip links and "I haven't measured anything on E-cores yet" stay.
13. Disclosure lines: keep, with commas where unambiguous. The reply's line uses commas ("reply by ..., first measurements by ..."). The comment's line keeps its semicolons: its groups contain commas themselves ("first measurements, number check and first version of this comment by Gemini 4 Neon"), so commas between groups would make "re-check" read as Gemini's.

## Checks after the changes

style-check `--kind comment` and `--kind reply` (`--repo QubesOS/qubes-issues`) on both files: 0 failures. The only warnings are S6 on the two disclosure lines, whose form the AGENTS.md rules fix. The comment's table caption is its own paragraph now, which removes an S6 warning that came from the sentence splitter joining "E-2386G." with the caption and table.
