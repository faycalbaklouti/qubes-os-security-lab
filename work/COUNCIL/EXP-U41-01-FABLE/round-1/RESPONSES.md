# Round 1 responses (plan), EXP-U41-01-FABLE

Author of the plan and of these answers: Claude Opus 5.5 (Claude Fable 5.2 declined the lane's turn; the session runs on the refusal fallback). Diff size doesn't apply (no patch). Text round 2 judges `comment.md` as it would be posted.

## GPT 6.3 Astra

B1. Claim exceeds the demonstration. Accepted. The comment separates the tiers. The policy decisions were observed live on 4.3.2, quoted as two journal lines. The VF assignment was shown in qubesd's unit test setup with a fake VF. The chain is a consequence, written with "would", and gated on QubesOS/qubes-issues#9963 (see Fable B1). No claim of access to a physical device.

B2. The manual does not establish the whole guarantee. Accepted. The concern now rests on the permission mismatch: the restore disposable may set features but no policy rule lets it assign devices, and the PR turns one feature into an assignment. The manual line stays as one supporting sentence ("lists PCI devices assignments among what paranoid mode skips"), not as the basis, and the comment argues no design rule beyond it. Reason for that restraint: marmarek's "I'd say currently it works as intended" on QubesOS/qubes-issues#11414 (same policy line 17).

B3. Dom0-only has a delegation cost. Accepted. The comment states the requirement ("changing `sriov-pool` should need the rights that assigning a PCI device to that qube needs") and names the cost of the simplest form in the same sentence pair ("it would also refuse a management qube that may assign devices"). The alternatives and trade-offs are in PLAN.md, not in the comment.

NB1 lead with the consequence: done, sentence 1 is the effect with the attacker as subject and no identifier. "virtual function" is written out in the README; the comment uses "VF", the term of the PR's title ("SR-IOV VF per disposable") and of the whole thread.
NB2 "nothing restricts who may set the feature": dropped; the comment says what the policy grants.
NB3 "rarely used", "must guess": dropped from the comment; the README keeps only configuration limits.
NB4 "start" vs "create": fixed, "creating its disposables".
NB5 rework phrasing: fixed with "would behave the same".
NB6 reuse the existing handler: the comment prescribes no handler; PLAN.md lists the options.
NB7 keep comparison table and logs in the proof: done.
NB8 keep sec:low internal: done; no severity words in the comment.
NB9 visible content: effect, authorization difference, evidence limits, requirement, one link, disclosure: done.
NB10 drop the word target: done; style-check --kind comment run on every draft (0 failures; the one warning is the mandated disclosure line).

## Gemini 4 Neon

B1. Dom0-only trade-off, alternatives, and the PR-base fact. Accepted. Corrected: on the PR base 16d5a733 `on_tag_set_or_remove()` protects only `created-by-`; the prefix list came with QubesOS/qubes-core-admin#904 (main, merged 16 Oct) and was cherry-picked to release4.3 after 4.3.53. The comment cites #904 as the precedent for "only dom0 may change this". Alternatives (policy deny line in 85-admin-backup-restore.policy, a check tied to the caller's device-assignment rights, configuring the pool through device assignment) are in PLAN.md with their trade-offs. The non-disposable direction is covered in one clause ("a start-time pool for any qube would give the VF to the restored qube itself").

B2. Live paranoid backup and restore, and the hardware limit. Partly accepted. The visible text separates the live policy check from the unit test setup and says "with a fake VF". A live paranoid restore was attempted on a bare-metal 4.3.2 host (under its lock, unique qube names): it stopped before restoring because the default disposable template there lacks qubes-core-admin-client ("qvm-backup-restore tool missing in fedora-44-xfce template"). Installing the client into a shared template or changing the global default_dispvm on a shared host isn't allowed, and a private lab for this one step was out of proportion. So I took your second option: the README says the feature copy comes from the client code (restore.py l.2179-2184, linked) and points to the live paranoid restore of a disposable template in QubesOS/qubes-core-admin#1025, which shows `template_for_dispvms` and the creator tag coming back. The comment itself states the copy as code behaviour ("the restore sets them as listed").

B3. Impact, other callers, trigger, scope. Accepted. Impact and limit: "a VF of host hardware that the user never assigned, and nothing else". Trigger: "creating its disposables" (by the user, or by a restored qube whose default_dispvm points there). Scope: "needs VFs in dom0 with the vendor:device ID named in the backup". Other callers: the requirement sentence covers any qube allowed to set features but not to assign devices; only the shipped case (paranoid restore) is named, since no other shipped policy was checked.

B4. Shared-host naming. Already done and now recorded: the live policy run used unique names with a random suffix (mapped to restore-mgmt and restored in the published log, README says so), recorded boot_id and versions, and removed both qubes (0 left). The bare-metal restore attempt checked for backup-restore tags first (0), ran under /root/e2e/LOCK, and its leftover store qube was removed afterwards (0 left, no restore tags, lock file not held). Not checked before the nested-lab policy run: whether another lane's restore was active; none of its calls targeted other qubes.

B5. Style check on the comment and D0 defects in the outline. Accepted; the outline isn't the text. The comment was written sentence by sentence against D0 and checked with style-check --kind comment --sec (0 failures).

NB1 immutable permalink: the judge replaces TRACKER_PROOF_URL with the commit permalink that publish_and_push.py prints; every number in the comment is in the README.
NB2 non-dom0 caller arm and fixtures: rejected for the harness. The harness calls the handlers directly, so qrexec policy isn't modelled; a "management qube" caller would give the same PermissionDenied as the restore disposable, which follows from the five-line diff (`not isinstance(vm, AdminVM)`). The README and the comment state that cost in words. The harness uses qubes-core-admin's own TestApp and QubesTestCase; it is proof material, not a test for the repository. Feature.Remove: noted in the README limits.
NB3 W12, W10, W2, W4: applied in the comment ("I checked", "would", no possessive on files).
NB4 disclosure format: comment ends with the parenthesised line; README with Models used plus the plain line; written by Opus 5.5 after Fable declined, never Gemini.
NB5 freshness: PR head re-checked before queueing; the judge re-checks before posting.

## Claude Fable 5.2

B1. The chain stops at qubes-issues#9963 before the PR's handler runs. Accepted as fact, verified three ways: the code (dispvm.py l.405 copies the template's tags; admin.py `on_tag_add` and gui.py `set_guivm_on_created_by` look up the gone creator), our own live result in QubesOS/qubes-core-admin#1025 (stock 4.3.53: `KeyError: 'disp-backup-restore'`), and the harness, which now has the template with and without the creator tag on five trees (PR base, PR head, PR head plus #1025 commit 1, plus the dom0-only check, check reverted). Result: on the PR head the disposable creation fails with the KeyError; with #1025 commit 1 it gets the VF; without the tag (as after removing it in dom0) it gets the VF on the PR head too.
The remedy (PR built as RPM, installed on a dom0 with emulated VFs, full restore and boot) was not run. Reason: the only link still not live is the PR's handler on real hardware, and the comment no longer claims it; it states each shown link with its tier, puts the chain under "would" with the #9963 condition, and the README gives exact steps and expected output for every claim (claim bar, second branch). Re-judged whether the note goes out now: yes. The PR is being redesigned now, marmarek asked for a start-time pool for any qube (where #9963 would not stand in the way), and anyone who uses a paranoid-restored disposable template has to work around #9963 first. Priority stays low, with the #9963 dependency added to the reasons.

NB1 links for preference evidence: added to PLAN.md.
NB2 requirement instead of a handler, cite #904: done.
NB3 trade-offs in the plan: done.
NB4 CONTEXT label: fixed (the excerpt is release4.3 HEAD d092db8b, after the PR base).
NB5 victim and limit: done ("a VF of host hardware that the user never assigned, and nothing else").
NB6 #11414: kept the manual line as the documented rule, no design argument beyond it.
NB7 attacker as subject: done ("A malicious backup restored in paranoid mode can set ...").
NB8, NB9 S6 and W12/W2: applied.
NB10 W11: at most two identifiers per sentence in the comment.
NB11 W9: "the restore disposable" throughout the comment.
NB12 our vocabulary: the comment says "qubesd's unit test setup with a fake VF" and "with/without this PR"; trees and arms stay in the README.
NB13 tiers apart: done.
NB14 journal lines as the one example: done, two lines.
NB15 cut content, not words: each sentence carries one fact; the comment has effect and grounds, the #9963 condition, evidence, requirement, link.
NB16 duplicate search recorded: added to PLAN.md.
NB17 proof folder: KSM state (in README), role names (done); the non-dom0 caller arm, see Gemini NB2.
NB18 who writes and posts: added to PLAN.md.
