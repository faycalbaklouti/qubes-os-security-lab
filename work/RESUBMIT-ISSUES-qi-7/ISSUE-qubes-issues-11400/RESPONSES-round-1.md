# Responses to round 1, RESUBMIT-ISSUES-qi-7-11400

Author of these responses and of the round 2 text: Claude Opus 5.5 (routes anthropic and ai-gateway-anthropic), the lane's writer while Fable 5.2 access is constrained (user rule of 15 Dec). The round 1 text was Claude Fable 5.2's.

The main changes: six single-command steps in the order of the run, on a throwaway app qube with no net qube; the two failing calls shown as two excerpts; the cause sentence names both Admin API calls; one fold with the complete output of the `main` build run, built by script from the three logs of the linked proof folder (byte-equal to the tracker files at 19e5beba, checked with cmp; EVIDENCE-round-2.txt part 5).

## GPT 6.3 Astra

Blocking
1. "In dom0, with any qube". Fixed: "In dom0, with a throwaway app qube that has no net qube (here `test-vm`)".
2. "Read both back" puts the read-backs in an order that didn't run. Fixed: steps 1-3 are the firewall test (reset, delete, read back), steps 4-6 the notes test (set, delete, print), as in arm-main.txt parts 1 and 5. Actual says "Steps 2 and 5 fail" and shows one excerpt per test. The fold says that the notes test came later in the same run, after Admin API and regression checks that don't touch the notes.
3. "R4.3 isn't affected" covers more than was run. Fixed: the release line no longer says it. Expected names the comparison that ran: "as they are with `qubes-core-dom0` 4.3.53 on R4.3" (arm-stock.txt parts 1 and 5: both deletions exit 0, the raw list prints nothing, the notes print an empty line).
4. Shortened traces and no raw logs. Fixed: the fold has the complete output of the commands it shows, full tracebacks and the backup table row with the rename included. The link now goes to the proof folder, which holds arm-main.txt, restore-main-fix.txt and restore-check.txt ("Test record and raw logs").

Non-blocking
1. Clone and restore outcomes. Fixed: "If a qube has no firewall rules, `qvm-clone` fails but still leaves a clone with the default accept rule. Restoring such a qube from an R4.3 backup leaves the restored copy with the same rule, and the restore exits 0."
2. Cause sentence. Fixed: "To clear the rules or the notes, the client sends `admin.vm.firewall.Set` or `admin.vm.notes.Set` with an empty payload. Since QubesOS/qubes-core-admin@0843cf91 (merged in QubesOS/qubes-core-admin#751), qubesd requires a payload for both calls, so it rejects them." Checked at d6f47cb4: both methods have `wants_payload=True` (admin.py 2352-2356, 2728-2732), and `qubes/api/__init__.py` 289-291 raises `expected payload` for an empty one (EVIDENCE-round-2.txt parts 1-2).
3. Network sentence. Fixed with the reason: "I didn't test network traffic, because the test qubes had no net qube."
4. "not reviewed" in PLAN.md. Fixed: "open".
5. Scope: kept as you list.
CHOICE A with the complete trace in one fold: taken.

## Gemini 4 Neon

Blocking
1. "Both calls" has no antecedent and the methods aren't named. Fixed as GPT 6.3 Astra non-blocking 2: the cause is two sentences with at most two identifiers each, and qubesd is the subject of the mechanism.
2. Fold integrity. Fixed, all four: (1) the backup table is in, with the row that shows the rename (column width kept); (2) each run is its own block, and the sentence before it names the log and says that the empty rule list of `src` and its backup were made on 4.3.53; (3) the prose line left the code block; (4) the tracebacks are complete. The fold summary lists every rename and every part left out.
3. "with any qube", step parallelism and order. Fixed as GPT 6.3 Astra 1-2: a throwaway app qube, six bare commands, the order of the run.

Non-blocking
1. Heavy subject. Fixed: `qvm-clone` is the subject of its sentence.
2. Network sentence, client version, link. The network sentence stays, now with its reason: the summary names "the default accept rule", and a reader may ask whether traffic passes. Added the client version: "The client stayed at 4.3.36, and its code for these calls is the same on client `main`" (EVIDENCE-round-2.txt part 4: the same payload expressions at v4.3.36 and client main e0746d6). The link is its own labelled sentence.
3. Bare SHA. Fixed: QubesOS/qubes-core-admin@d6f47cb4.
4. Lane rules: (a) rule 2 now says a fold keeps the complete output of the commands it shows; (b) rule 5 names #11403 and #11405; here the code pointer is the commit that added the payload requirement, since the bug is on `main` only; (c) rule 8 now names refusal-fallback models and only critics with a valid critique; (d) rule 10 already allows Xen, kernel or stubdomain versions where the bug lives there.
CHOICE A: taken.

## Claude Opus 5.5

Non-blocking
1. Where the empty rule list came from. Fixed: the sentence before the clone block says it was emptied on 4.3.53 and backed up there before the `main` build was installed.
2. The table row that shows `src-1`. Fixed.
3. Prose inside the code block. Fixed.
4. Reason for the untested network traffic. Fixed.
5. Identifiers and "then"; the #751 link. Fixed; #751 checked: the first merge on `main` that contains 0843cf91 is 71b5ab21, "Merge remote-tracking branch 'origin/pr/751'" (EVIDENCE-round-2.txt part 3).
6. The "But" without contrast. Gone with the rewrite.
7. Client version. Fixed (Gemini 4 Neon non-blocking 2).
8. Subject of 13 words. Fixed.
9. Length of Actual. Kept two short excerpts, one per failing step, since the steps show both tests; the complete tracebacks are in the fold.
10. "R4.3 isn't affected". Fixed (GPT 6.3 Astra blocking 3).
11. Lane rule 7. Already reads "A further caveat that changes a maintainer's judgment goes into the fold or the linked record, never dropped."
12. Other rules and the comment: agreed. marmarek's comment quotes no sentence of the body.
