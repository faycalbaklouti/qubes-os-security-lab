# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11372

Revision after this round: Claude Fable 5.2 (most edits, new title, workaround wording), Claude Opus 5.5 (refusal fallback for Fable in this turn: "In step 4" in Actual behavior, the tag sentence without a second PR link, the model line, this file). A clean rerun of the steps on a throwaway disposable template was tried by Fable and stopped: the lab didn't finish the preloads for that template, so the fold stays the published run (trace 09).

G = gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, starting configuration. Fixed: "Use a test system, because the steps change the default disposable template, here `default-dvm`. It must have only its default `accept` rule." Step 2 waits until both preloads exist and `preload-dispvm-completed` is 1 for both (fold: "completed=1" for both before the change; the template directory has no firewall file).
- G-B2, attacker capability. Fixed: "An attacker who runs code in a preloaded disposable can still reach network destinations that the user blocked on its disposable template after it was preloaded." The HTTP result is a separate sentence.
- G-B3, incomplete substitution note. Fixed: "In it I replaced my test label with `preload` in request names and file names and shortened the path of the server log. I also wrote `server` and `test system` for the two machines." This covers the request names, the temporary output files, the packet-capture file and the listener log.
- N-B1, harness lines in Actual and the hidden packet line. Fixed: Actual behavior shows the output of the step-5 command (disposable name and HTTP code) and says what step 4 listed. The one packet line of the third request stays in the fold, and the text says it "belongs to an earlier connection" (it is a FIN from port 18080 to port 47390, an earlier connection).
- N-B2, undeclared edits, missing end cut, `changes.log`. Fixed for the first two: every substitution is declared (see G-B3), and the note says `[...]` also marks "the rest of the run"; the fold ends with `[...]`. Rejected for the third: the `changes.log` sentence is part of the published trace's own comment block, and it tells the reader the test system was restored. It names no host, lab or tool. Editing inside a published comment would be an undeclared change.
- N-B3, workaround for a template with its own setting. Fixed: "Workaround, tested for the default disposable template: run `qvm-features dom0 preload-dispvm-max 0`, wait until `qvm-features default-dvm preload-dispvm` prints nothing, and set the value back. ... A disposable template that is not the default one uses its own `preload-dispvm-max`." (`get_feat_preload_max`, dvmtemplate.py at v4.3.53).
- O-B1, title written by Gemini 4 Neon. Fixed: Claude Fable 5.2 wrote "Preloaded disposables ignore later firewall changes to their template [sec:mid]". It keeps the tag of the kind review. "and tags" is gone, because the security grounds are about the firewall; the tag case is one sentence in Additional information. The model line says "title by Claude Fable 5.2". The queue item carries the title as its own key and says it replaces the kind review's retitle for this issue.

## Non-blocking

- G-NB1, Expected. Fixed: "All three requests should fail."
- G-NB2, the sentence that repeats the title. Fixed: the summary no longer mentions tags; it keeps one mechanism sentence (the net qube keeps the old rules, qubesd hands the disposable out), which names the boundary. The two test sentences are short and separate.
- G-NB3, 15 GB. Fixed: "when Xen reports at least 15 GB of memory", both links kept.
- G-NB4, who sent and who answered. Fixed: "They sent the first two requests, and both reached the server. A newly started disposable sent the third request, and it failed."
- G-NB5, packet count. Fixed: the visible block has only names and HTTP codes; the packet line is explained next to the fold.
- G-NB6, which test showed the tag case. Fixed: "Tags go stale the same way. In the test of the proposed fix, the package without the fix handed out a preloaded disposable that lacked a tag just added to the template. I didn't test a policy rule that uses such a tag."
- G-NB7, the workaround result. Fixed: "In my run none of the three requests reached the server after that." The earlier failed workaround is not mentioned.
- G-NB8, link text and one fix link. Fixed: "preload check at v4.3.53"; the PR is linked once, after "Proposed fix".
- G-NB9, fold introduction and the directory listing. Partly: the substitution note stays above the fold, as in the other issues of this batch, so the visible text declares every edit. The directory listing stays: it shows that the template had no firewall file before the change.
- G-NB10, quoted text. No change needed.
- G-NB11, model line and the PR tag. Model line fixed (see O-NB9). The tag of QubesOS/qubes-core-admin#1015 is its own queued item (SEC-KIND-XFAM-QubesOS-qubes-core-admin-1015.json, retitle to `[sec:mid]`).
- N-NB1, starting state, waiting, tags in the steps. Fixed: the starting-state sentence; step 1 sets the value and step 2 waits; the steps cover the firewall case only, and the tag case is stated as coming from the PR's run.
- N-NB2, "replace ... by". Fixed: "with".
- N-NB3, tense and progression in the summary. Fixed by the rewrite (present tense, pronoun links, one sentence on how common the setup is).
- N-NB4, impact bound and tags. Fixed: "Only disposables that were already preloaded when the rules changed are affected." and "I didn't test a policy rule that uses such a tag."
- N-NB5, permalink. Fixed: L449-L481. "It doesn't compare firewall rules or tags." covers the missing refresh; the event handlers are the PR's subject.
- N-NB6, tag paragraph and fold note. Fixed: one PR link; the fold note has one short sentence per kind of edit, so every edit is declared.
- N-NB7, model line. Fixed.
- O-NB1, "bypass". Fixed (see G-B2).
- O-NB2, step 1 verb. Fixed: "Set the number of preloaded disposables to 2:".
- O-NB3, what listed `accept`. Fixed: "In step 4, both preloaded disposables still listed `accept`." The fold also shows the QubesDB entry in the net qube.
- O-NB4, "its own path". Fixed: removed.
- O-NB5, the packet line. Kept in the fold and explained.
- O-NB6, "The tag case comes from". Fixed (see G-NB6).
- O-NB7, workaround commands. Fixed (see N-B3).
- O-NB8, substitutions. Fixed (see G-B3).
- O-NB9, model line and the Opus credit. "verification by Claude Fable 5.2, Gemini 4 Carbon and Claude Opus 5.5": Fable and Carbon from attribution.json for #11372; Opus 5.5 ran the stock run of PR #1015 (attribution.json, lane L4-e2e-net), which the tag sentence cites.
- O-NB10, PR #1015 retag. Out of scope here; already its own queued item (see G-NB11).
- O-NB11, fact checks. No change needed.

## Choice

All three critics chose option A of PLAN.md. A is kept.
