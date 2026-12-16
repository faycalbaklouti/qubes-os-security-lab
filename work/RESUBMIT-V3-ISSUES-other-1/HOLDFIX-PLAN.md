# Hold fixes for three issue-edit items (16 Dec)

The pre-judges held three of this lane's issue-edit items. None of the holds questions the text itself. This plan answers each one and changes as little as possible.

## Gizooyx/qubes-os-helper#1 (item RESUBMIT-V3-ISSUES-other-1-qubes-os-helper-1)

Hold: the fold in body.md still says `Full logs: PROOF_URL`, and the edit must go out with or after the PR #2 revision, which was held for authorship.

Facts checked:
- The #2 revision lane (RESUBMIT-V3-Gizooyx-qubes-os-helper) has already rewritten the revision on Claude Opus 5.5. Its 03:59Z verdict says the Gemini code from ddc2c72 is gone from the tree (cf56cba5), and code, body, proof and councils pass. Its only open point is a missing title_file, and its own hold fix was requested at 04:48Z. No code in this lane's item needs rewriting: body.md is text this lane wrote on Opus 5.5 (verdict check 6 passes).
- Its proof is published: tracker commit 1036fbe59f8cb79d00b0395d8d2557ab64ef05d3, proofs/Gizooyx__qubes-os-helper__2-r3/. trace-live.log lines 20, 22 and 23 there are the three quoted [stock] lines, byte for byte. README line 10 gives GNU tar 1.35 and bare-metal Qubes OS 4.3.2, and line 5 gives main 53da352. All of these match the fold.

Options:
1. Point PROOF_URL at the r3 README permalink (1036fbe). It is the proof the #2 revision links, so issue and PR show the same run.
2. Point it at r2 (8f07a23). r2 also holds the lines, but it is the older run, and the #2 revision no longer links it.

Choice: option 1. Replace the whole fragment `Full logs: PROOF_URL` with `Full logs are on the [proof page](<r3 permalink>).`, the same form as the onion-grater and quBSD texts. models_step.py then adds the #1 model section to the r3 README, pushes it, and repoints this link and `proof` to that new commit. The judge confirms that the links resolve there. The plan council (rounds 1-2) found two facts that were too strong: "The only visible sign" (the GUI was not watched on screen) and "Salt ... runs them as root" (the linked grains page doesn't say that about `_modules`, and no highstate ran). It also found the workaround's "until #2 is merged". FACTS.md is corrected: what was shown, the execution-modules doc with its sync-at-highstate sentence marked untested, "until you run a version with the fix from #2", the r3 proof link, and a one-sentence disclosure. Because facts changed, prose_writer.py writes the body again in a clean context with the same three examples, followed by one cut-only prose round (at most three) and style-check. The title doesn't change. Set the item's `proof` to the same permalink, so models_step.py lists the models for #1 on that page. Order: the judge applies #1 only once #2 shows the reviewed revision (tree cf56cba5, title "Copy only the requested folder or formula from a qube [sec:high]"), in the same pass or later. #1 is held whenever #2 is held or changed. 

## BawdyAnarchist/quBSD#13 (item RESUBMIT-V3-ISSUES-other-1-quBSD-13)

Hold: the proof page's model list for #13 leaves out GPT 6.3 Astra, whose cuts from both prose rounds are in the final text.

Change: add one key per step to the item's `models`:
- `prose_council`: GPT 6.3 Astra (openai/gpt-6.3-astra), cut-only prose rounds 1 and 2, with cuts kept in the final text, plus its reader check.
- `fact_sheet_plan_and_edits_after_council`: Claude Opus 5.5 (this lane).

body.md and the title stay unchanged. models_step.py regenerates the page section and repoints the body's proof link to the new tracker commit. This lane doesn't push to the tracker.

## Whonix/onion-grater#15 (item RESUBMIT-V3-ISSUES-other-1-onion-grater-15)

Hold: the narrowed body says #16 fixes only the HS_DESC problem, but the live #16 still has its old head and title. The #16 revision item (RESUBMIT-V3-Whonix-onion-grater-PR-16: new head e86e28f, new title "Restrict HS_DESC events to the client's onions and lookups [sec:mid]") has no verdict yet.

Check: the body's fix sentence ("#16 passes a remote client only the HS_DESC events about its own onion services and its own lookups") matches that revision's title and body. Nothing in the text changes.

Change: state the order in the notes as a condition the judge can check. Apply only after the #16 revision is posted with head e86e28f, in the same pass or later. If #16 is held or changed, hold this item too. Add the same two `models` keys as for quBSD, because GPT 6.3 Astra's cuts are in this text as well. The qubes-os-helper item gets them for the same reason.

## Not changed

Only the helper issue body is regenerated. The other bodies change only in the proof links that models_step.py repoints. No title changes, no mentions, nothing posted. The helper's reproduction steps use a scratch folder (~/helper-test), never the real home folder (plan round 3). The helper item's `models` records the new body from its own writer and prose-round records. The qubes-bsd-guests#1 edit was already posted (JUDGE-QUEUE/done). Its proof page's model list names GPT 6.3 Astra as a reviewer but not as the author of prose cuts, so SUMMARY.md lists that as a follow-up for the orchestrator. heads#2280 stays stopped (STOPPED.md).
