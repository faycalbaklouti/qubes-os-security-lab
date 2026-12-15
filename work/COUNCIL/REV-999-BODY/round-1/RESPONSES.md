# Round 1 (plan) responses, REV-999-BODY

Critics: Gemini 4 Neon (5 blocking), Claude Fable 5.2 (4 blocking), Gemini 4 Carbon (5 blocking, spare). GPT 6.3 Astra
returned only a one-line acknowledgement (failed, no points to answer). The round ran with the drafts as context, so
the answers below change the drafts directly. Outcomes: fixed, rejected (with the reason and evidence), or out of scope
(with where it goes).

## Blocking points

1. Reply placement, top-level instead of thread r4892618763 (Fable B1, Neon B1, Carbon B1). **Fixed in the plan.** The
   reply belongs in that thread: the design question answers it, our 11 Dec reply there describes deleted code, and Ben
   asked for replies in the review thread (desktop-linux-manager#338). The text is written to read correctly in the
   thread. The executor can post only top-level comments, so SUMMARY.md tells the judge to post it with
   `POST /repos/QubesOS/qubes-core-admin/pulls/999/comments/4892618763/replies` and names top-level as the fallback.
   The `domain-load` thread (r4892909983) gets no reply: our reply there still matches the commit (Fable NB, Carbon B1).
2. Reply paragraph 2 misstates his sketch and gives an unclear reason (Fable B2, Neon B1, Carbon B2). **Fixed.** The reply
   now states his suggestion in his terms (remove expired rules from `self.rules`, return something like the next
   expiry), gives the one reason (`save()` already skipped expired rules when writing, so it drops them in the same loop
   and `_expire_rules()` has nothing left to return), and asks a direct question, as C6.3 and D5.3 ask for a deviation
   from a maintainer's design. No single-pass claim (Fable: the helper walks the rules again).
3. Reply numbers and list of removed code (Neon B2, Carbon B2). **Rejected in part.** The size pair stays: the lane brief
   asks for it, the force-push removes +589 -26 from the PR page so the diff doesn't show it, and his remark was about an
   amount (Fable agrees, C6.4). Kept to one pair. The removed-code list stays as one clause because the brief asks for
   "what was removed"; it names the duplicated pieces his remark is about, without the 438-line count (W8). Fixed: the
   opening pronoun (now "I rewrote the PR"), "The rewrite removes" (T6), the dangling participle.
4. Verification sentence can be read as a test of stock code (Fable B3). **Fixed:** "I tested this commit's
   `qubes/firewall.py` and `qubes/vm/mix/net.py`, backported to 4.3.53 and installed as an RPM on Qubes OS 4.3.2", and the
   After fold says the RPM came from an earlier backport revision with identical files (link to backport-equivalence.txt).
5. Removed-qube behaviour missing (Fable B4). **Fixed:** "The timer callback skips a qube removed in the meantime, where
   stock qubesd logs a traceback." The Before fold shows those three tracebacks.
6. Model lines unverified and contradictory (Neon B3, Carbon NB). **Fixed:** the body splits "code review" (shape rounds:
   GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) from "text review" (this lane's critics), so Fable 5.2 isn't shown as a
   reviewer of its own patch. Text and reviewers are filled from the council summaries and this lane's transcript
   (SUMMARY.md); the reply's disclosure names only the reply's steps (D5.1). The two S6 warnings on these fixed-form
   lines stay, with their sentence in NOTES.md.
7. Cause paragraph: informal "goes straight to", missing fail-closed behaviour, joined propositions (Neon B4, Carbon B5,
   Fable NB). **Fixed:** split into the core fix and a second paragraph on what goes beyond it. It says qubesd logs a
   warning and starts anyway when it can't load a `firewall.xml`, and that using that qube's firewall still fails, as
   before (`test_190_domain_load_firewall_broken`). "Saving now also drops expired rules from `self.rules`" marks the
   new behaviour (Carbon: it wasn't main's).
8. Grounds paragraph: basics, attacker not the subject, repeats paragraph 1, quoted UI string, 8 s offset, narration split
   from verification (Neon B5, Carbon B4, Fable NB). **Fixed:** the effect sentence has the compromised qube as subject;
   no Qubes basics; precondition and how common in two sentences; no quoted UI literal ("Qube Settings can grant full
   access for a set time", from `ui/settingsdlg.ui`); one short demonstration clause with the qube as the sender; before
   and after numbers now sit together in the verification paragraph, without the 8 s offset. **Rejected:** merging the
   grounds into paragraph 1. D2.1 puts the user-visible problem first and the grounds second, and D4.1 lets a PR label
   them; paragraph 1 is the user's view, the grounds the attacker's.
9. Proof README fails `style-check --kind issue`, placeholders handed to the judge (Carbon B3). **Out of scope here:** lane
   REV-999-PROOF is rewriting README.md and traces.md in place right now (started 18:26 UTC) and runs that check; it
   also handles "firewall qube" versus "net qube" there. The placeholders stay because the proof isn't published yet
   (push.md step 8): SUMMARY.md gives the exact substitution and the gate (no `<PROOF_` left, style-check on the
   substituted bytes, under 65,536 characters, every link target present: 19 of 19 exist now).

## Non-blocking points

- Fable: grounds wording, split opt-in from restart, restart claim not on the linked page. Fixed (two sentences); the
  restart claim comes from `%systemd_postun_with_restart qubesd.service` in the spec and isn't a number on the proof
  page. Asking REV-999-PROOF to add the spec line is left to the judge (noted in SUMMARY.md).
- Fable: "Loading and cloning now schedule it too, and ..." three propositions. Fixed (split, "start" used throughout).
- Fable: cut "Putting the stock package back brought the bug back." Fixed (the third fold says it).
- Fable: proof link only on the backport clause. Fixed (first verification sentence).
- Fable: reply's dangling participle and repeated fourth sentence. Fixed.
- Fable, Neon: the plan's "near 250 words" is wrong. Fixed in PLAN.md (measured counts recorded).
- Fable: "Traceback: 1" in the After fold unexplained. Fixed: fold comment with the two journal lines (qvm-appmenus for
  `test-bad` losing its connection while qubesd restarted), marked as coming from the full journal, which the proof
  doesn't include.
- Fable: README and traces.md terms, second copy of the folds. Out of scope: REV-999-PROOF owns those files now.
- Fable: weigh the data-leaks page ("not intended to be a leak-prevention mechanism"). The grounds claim only that the
  user's time limit on the qube's network access fails, not leak prevention. The kind stays `sec:mid`, as on
  qubes-issues#11319 and as earlier judges set it; SUMMARY.md flags the page for the judge, who owns the kind.
- Fable: the domain-load thread reply still matches. Fixed in PLAN.md.
- Fable: push.md "Not before". The queue item's `not_before` is empty (C6.2, user 14 Dec); push.md belongs to the code
  lane and is left as is, noted in SUMMARY.md.
- Fable: fold 1 summary is a list of unlike items. Fixed: "the expired rule stays in the net qube in both cases, up to 10
  minutes after expiry".
- Fable: "Kimi K3" spelling. Kept: it is the spelling of the prepared line in RESUBMIT-ATTRIB/attribution.json; the raw id
  there is `nebius/moonshotai/Kimi-K3`.
- Fable, Neon: size after substitution. Checked: 61,508 characters with a 40-character commit permalink.
- Neon: three link targets not named in README. They exist in the proof folder (19 of 19 targets checked).
- Neon: "after it expires if qubesd restarts before the expiry" repeats expir*. Fixed ("after it ends if qubesd restarts
  in the meantime").
- Neon: transition into the test_006 sentence, name `qubes-core-dom0` with 4.3.53. Fixed ("The existing ...", "the stock
  `qubes-core-dom0` 4.3.53").
- Neon: fold 2 lacks the backport-equivalence link; fold 3 excerpt partial. Fixed (link added; fold 3 comment and link to
  journal-firewall-lines-3-stock-again.txt).
- Neon, Carbon: `firewall:` prefix warning. Answered in REV-999-DEDUP NOTES.md (11 `firewall:` subjects in
  `git log -- qubes/firewall.py`, 8 by Marek); the title stays the commit subject plus the tag.
- Neon, Carbon: re-read the live PR before editing. Done by this lane at the end (SUMMARY.md) and by the executor, which
  holds on a moved head or newer activity.
- Carbon: test_006 aliasing reason. Not added: the commit message names the two causes; the aliasing is in the diff.
- Carbon: "the same firewall code" vague. Fixed (see blocking 4).
