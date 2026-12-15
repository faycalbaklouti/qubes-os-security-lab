# PR text, round 6: responses (author: Claude Opus 5.5, 2026-12-15 ~21:55 UTC)

Result: `blocking` (3 valid critiques, 2 blocking points: GPT 6.3 Astra 1, Gemini 4 Neon 1, Gemini 4 Carbon 0). Both blocking points are the same sentence. Round 7 judges the revision.

## openai/gpt-6.3-astra

- BLOCKING, "I reproduced these cases on bare-metal Qubes OS 4.3.2 with stock packages." is narration and test environment in the visible text. Accepted: the sentence is gone. A `sec` item still needs one short factual clause of what was shown in its first lines (D2.1 item 2, D4.1; Neon's and Carbon's remedies; `style_check.py` fails the security-grounds check without it), so the paragraph now ends with an outcome only, with no environment and no first person: "With a slow lookup, packets to blocked destinations leaked past the net qube for 2.2 to 4.0 seconds on Qubes OS 4.3.2." The spans are those of the stock arms in F2-2 to F2-5 and L1, 2.18 to 4.04 s (`traces/stock-before/f2/counts.txt`, `traces/stock-after/f2/counts.txt`).
- Title: kept, as suggested.
- "The leak needs the old net qube to stay running and to hold less strict rules for the address." Applied with Carbon's point: "The net qube must still hold less strict rules for the qube's address."
- Security grounds and anchor: kept. The tie to type 3 is now explicit: "When the software isn't malicious, these packets are an unintentional leak, which the documentation says the Qubes firewall "can fully protect against" (type 3)."
- Cause sentence: shortened to "qubesd publishes a qube's rules in the QubesDB of its net qube and leaves them there after the qube stops or moves to another net qube." "publishes" stays, since it names the mechanism that the fix changes.
- "Agents in current templates handle these rules": replaced, with Carbon's point, by "qubesd already writes the same rules for an empty rule list, and removing the entries instead would make qubes-firewall report a parse error." No claim about agents in general is left.
- Limitation visible, installation caveat, Mirage and merge conflict in the Testing fold: kept.
- Testing fold: added "In one of them, a `netvm` change while the old net qube shuts down, qubesd logged the same unhandled exception on both packages, and the change took effect." and "In the test container, the whole test suite had the same 50 failures or errors on this commit as on `main`." (folds 5 and 8, `unit/ci/failed-ids-main.txt`).
- CI fold wording, `Related to`, model line and disclosure last: kept.
- CHOICE `[sec:low]`: kept.

## ai-gateway/gemini/gemini-4-neon

- BLOCKING, the same sentence, also because it states the result without the slow-lookup condition. Fixed as above; the condition is now in the clause itself.
- Subject left implicit ("even non-malicious software"), "The leak": the first sentence now names it, "any software in the qube, malicious or not, can then send packets past the net qube to destinations its rules block, and it needs to control only its own traffic", and the next sentence ties the documentation to type 3 only. "The leak" is gone.
- "That can happen" / "It can also happen" chain and the repeated setup: now one sentence, "This happens after the user tightens the rules of a halted qube or of a qube behind another net qube, and after a new qube with stricter rules gets the address of a deleted one.", and the next sentence repeats the noun ("The old rules apply until ..."). Paragraph 3 alone states the mechanism.
- "there" after "changes its net qube": now "behind the net qube it leaves".
- Fold 1 refers to "the table" that sits in another fold: its summary is now "Stock qubes-core-dom0 4.3.53-1: cases F2-1 to F2-5 and L1", and both mentions say "the table in the Testing and verification fold".
- Semicolon in the fast-lookup fold: split into two sentences.
- CHOICE: kept.

## ai-gateway/gemini/gemini-4-carbon

- "the old net qube" not introduced, and the pronoun chain: applied, see above.
- "bare-metal" in the visible text: removed with the sentence; it stays in the Testing fold.
- The sentence on agents in current templates: folded into the explanation of the fix, see GPT above.
- "When DNS replies took 0.1 seconds": checked in `scripts/dnsd.py` (0.05 s per answer for `fast.example.com`) and `setup-state.txt` (lookup 0.12 s). Now "When a lookup took about 0.1 seconds". The first sentence of the fold now speaks of lookups too, "A test DNS server made the lookups for `dsthost=` rules take 2.5 to about 10 seconds" (2.5 s and 3 s per answer, a 9 s hold for the start-up name; the proof README says "A `dsthost=` lookup takes 0.1 s, 2.5 s, 3 s or about 10 s").
- The scripts' location: checked in `scripts/lib.sh` (`D=/root/e2e/run`), `00-setup.sh` (creates the test qubes, copies the helpers from `$D`) and `30-swap.sh` (`$D/rpms/`, `PATCHED-NAME`). Fold 1 now says "The scripts expect to sit in `/root/e2e/run` (`D` in `lib.sh`), with both packages and a `PATCHED-NAME` file in `rpms/` there, and `00-setup.sh` creates the test qubes." The proof README got the same as a bullet under "What is tested".

## Changes no critic asked for

- #1011 sentence: "A merge with #1011 conflicts, so whichever of the two is merged second needs a rebase." It no longer names a file: the current head of #1011 (a64b06fa) conflicts in `qubes/vm/mix/net.py` (`patch/merge-check.txt`), and its planned revision (1f6843f5, queued at 21:30 UTC) conflicts in `qubes/tests/vm/mix/net.py` (checked 21:35 UTC), so the sentence holds in either order.
- Proof README: code blocks have a language, the sha256 moved out of the table into the sentence below it (render check: 0 errors, 0 warnings), "within 2.2 to 4.0 seconds" is now "over", the documentation link has the same anchor.

`style-check --kind pr-body --sec`: 0 failures, 1 warning (S6 on the required `Models used:` line).
