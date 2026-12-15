# PR text, round 7: responses (author: Claude Opus 5.5, 2026-12-15 ~22:00 UTC)

Result: `clean` (3 valid critiques, 0 blocking points: GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes", Gemini 4 Carbon "ready"). All three found the same number to fix, so the non-blocking changes below were applied and round 8 confirms the text that ships.

## openai/gpt-6.3-astra

- T7, W8, "for 2.2 to 4.0 seconds" leaves out the IPv6 case V1 (5.78 s). Accepted, with a number instead of "several seconds", since the bound is what a reader checks against the folds: every stock case in which blocked packets passed (F2-2 to F2-5, L1, V1, V2, D1, both stock arms) spans 2.18 to 5.78 s (`traces/stock-*/{f2,ipv6,debian}/counts.txt`). Now "for 2.2 to 5.8 seconds".
- W7, S6, T3, the first security-grounds sentence repeats the opening and "its rules" is ambiguous. Applied: "software in the qube needs to control only its own traffic to get packets past the net qube to blocked destinations, and it doesn't have to be malicious." The next sentence ("When the software isn't malicious, these packets are an unintentional leak ... (type 3)") stays, as suggested.
- S6, S7, split before the address-reuse case. Applied: "This happens after the user tightens the rules of a halted qube or of a qube behind another net qube. A new qube with stricter rules can also inherit the address of a deleted qube."
- Title, cause, design, exceptions, evidence placement, references, disclosure: "keep". Kept.
- CHOICE `[sec:low]`, outcome visible and procedure folded: kept.

## ai-gateway/gemini/gemini-4-neon

- W7, "behind the net qube it leaves": "it" sits right after "another running qube". Applied: "The rules stay if another running qube behind the old net qube has the same address, which a manually set IP allows."
- S2, W7, S6, eight-word subject and the pronoun shift in the first security-grounds sentence: applied with GPT's point above; the subject is "software in the qube" and "it" has one referent.
- T3, three sentences in a row open with "qubesd": the second now opens "It now replaces them with drop-all rules ...".
- W8, the range: applied as above.
- The first trace fold tells the reader to run from the proof's `scripts/` folder and then says the scripts expect `/root/e2e/run`. Applied, as in the proof README: "In dom0, the files of `scripts/` go to `/root/e2e/run` (`D` in `lib.sh`), with both packages and a `PATCHED-NAME` file in `rpms/` there. In that folder: `./00-setup.sh ...; ./52-all-fix.sh ...` (its whole output is `job.log`). `00-setup.sh` creates the test qubes."

## ai-gateway/gemini/gemini-4-carbon

- T7, the range: applied (upper end raised to the IPv6 run).
- W7, "it leaves": applied as above.

`style-check --kind pr-body --sec`: 0 failures, 1 warning (S6 on the required `Models used:` line).
