# Responses, round 1 (plan for the hold fixes), author Claude Opus 5.5

## Blocking

1. Permalink can't show the added model list. Accepted, and the plan already handles it, now in plain words. The item's `proof` and the body link point at r3 (1036fbe). The pipeline's models_step.py runs before the re-judge. It adds the #1 model section to proofs/Gizooyx__qubes-os-helper__2-r3/README.md, pushes it through the gate, and rewrites every `.../blob/<sha>/proofs/Gizooyx__qubes-os-helper__2-r3/` link in body_file and in `proof` to the new commit (models_step.py, `repoint()` and `list_models()`). The same happens for quBSD#13 and onion-grater#15. This lane has no push rights and doesn't do it by hand. The notes ask the judge to confirm that all three links resolve to the commit that holds the model section.

2. "The only visible sign is Detect listing Salt folders such as `_grains` as formulas". Rejected, with evidence. At 53da352, `_run_detect()` puts every returned name into the visible list (qubes_helper/tabs/salt_formulas.py lines 155-156: `self.detected_list.clear()`, `self.detected_list.addItems(names)`), and the status line shows the count. Both writes end with rc=0 in the published trace (trace-live.log lines 22-23, `rc=0`), so the runner reports success and shows nothing else. The sentence matches the code and the trace.

3. "Salt syncs custom modules ... runs them as root in dom0 at the next highstate". Rejected. The body doesn't claim this was shown. The shown result is the file writes ("Copying a formula also wrote a root-owned top file and Salt module"). The highstate sentence is documented Salt behaviour with its source linked, and the fold says "I verified the file writes without running a highstate." Two prose rounds and the pre-judge's claims check passed it as written.

4. Re-run the writer and an independent review. Rejected. The orchestrator's instruction for these holds says to rewrite a text only if a fact in it changed, through prose_writer.py and one cut-only round. Points 2 and 3 don't change a fact, and the only change is the proof link that replaces the placeholder. style-check on the edited body gives 0 FAIL and 0 WARN. The pre-judge re-checks the whole text on the re-judge, and that check is independent of this lane.

5. qubes-bsd-guests#1. Out of scope as its own item. That edit was already posted (JUDGE-QUEUE/done/RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1.md), so it can't be held. Its record's `review` already names GPT 6.3 Astra among the reviewers, but doesn't say its prose cuts are in the text. SUMMARY.md lists this as a follow-up for the orchestrator: add a `prose_council` row to that proof page's model list. The posted issue text doesn't change.

## Non-blocking

- Lead with the result, shorten the version line, move the cause list to #2, one-sentence disclosure. Not taken. These are wording changes with no fact change, and point 4 explains why the text stays. The disclosure has the form the judges passed on all four texts, including the posted bsd-guests one.
- Replace the whole fragment. Accepted. The plan now says the whole `Full logs: PROOF_URL` fragment becomes `Full logs are on the [proof page](...).`, which is what the edited body has.
- Order within the pass. Accepted. The notes now ask the judge to confirm that #2 shows the reviewed head and tree before applying #1, and to hold #1 if #2 is held or changed. The same applies to onion-grater#15: #16 must show head e86e28f and the title "Restrict HS_DESC events to the client's onions and lookups [sec:mid]".
- Roles must match each record. Checked. The two prose rounds of all three items ran on openai/gpt-6.3-astra (actual gpt-6.3-astra) per each round's SUMMARY.md. Existing keys stay as they are. The new keys name this lane's hold-fix work and this plan council.
- Gizooyx conventions. Noted. Nothing else changes in this batch.
