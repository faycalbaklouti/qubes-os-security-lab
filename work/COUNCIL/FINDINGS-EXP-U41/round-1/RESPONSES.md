# FINDINGS-EXP-U41, round 1: answers to every point

Author of the pages and of these answers: Claude Opus 5.5. Round 1 result: blocking, 17 blocking points from three valid critics (GPT 6.3 Astra 8, Gemini 4 Neon 5, Gemini 4 Carbon 4). Claude Fable 5.2's answer held no critique (only a routing line), so it doesn't count as a review.

Diff size: 52 files, 7,173 insertions before; 63 files, 7,614 insertions after. It grew because the critics asked for evidence that was missing: the two CI job excerpts, the second test change and its 81-test log, the outer VM boot script, and three small read-only check scripts with their logs.

## GPT 6.3 Astra, blocking

1. "The user only has to restore..." (advisory 67, restore proof). Accepted. The sentence is gone. Both leads now say that released Qubes OS is not affected, name the prerequisites (pull request merged, VFs in dom0, QubesOS/qubes-issues#9963 fixed), keep the two observations apart, and end with "No test ran the whole chain".
2. Copies of other VFs' frames extended to real cards (advisory 66). Accepted. The lead says "on the emulated card" and "Real cards were not tested". "Who is affected" says the read of another VF's traffic depends on how a real card handles a frame matching two filters, untested. The audit table row and the igb proof say the same.
3. Self-check covers only PCI domain 0000. Accepted. The glob is now `*:*:*.*`. Checked on a copy of the sysfs layout with two domains (scratch) and run on a Qubes OS 4.3.2 test dom0 (log in the igb proof folder). The text says what no output and `sriov_numvfs=0` mean.
4. The feature loop hides errors. Accepted. stderr is no longer discarded, and the text says which output means what. The exit statuses come from `qvm_features.py` (qubes-core-admin-client 1b6f690: `KeyError` returns 1) and from a run on a 4.3.2 dom0: unset feature gives no value and `exit=1`, an unknown qube gives an error and `exit=2` (self-check log in the proof folder).
5. Destructive steps not disclosed. Accepted. "How the runs were made" says that `live-policy.sh` first shuts down and removes qubes with the two test names, and that `run-chain.sh` removes and recreates its worktrees. The igb and nested-system pages got the same kind of note.
6. "Live" includes unit tests, pciback versions wrong. Accepted. The legend separates Live, Unit test, Source and Rechecked. The version table gives 6.18.66 and 7.3.7 for source reading and 6.18.64-1 for the live checks.
7. "Seven functional problems", missing observations, diff scope, CI claim. Accepted. The page now has a table of ten problems, each with its evidence. `test_013` is confirmed from the public CI test job (1054 tests, 1 error) and listed. The named-disposable concern and two more remarks are under "Reported by the first pass, not tested". The first pass's work trees still exist, so each "after" run is tied to its tree: head plus a two-file change (now published, with its 81-test log) for the spec check, and the rebased tree plus the `pci.py`/`sriov.py` diff for the rest. Both CI jobs are linked, with excerpts in the folder. The build job's log itself names the unpackaged file.
8. "Nothing else was changed". Accepted. Each proof README lists the classes of replaced identifiers (paths, host name, test file, module and class names, output prefixes and markers, container and image names, renamed scripts) after a new file-by-file diff against the sources, and then says "All other bytes are as recorded".

## GPT 6.3 Astra, non-blocking

1. Define PF, ambiguous pronoun. Accepted.
2. "by reading the current mainline source". Accepted: "In Linux v7.4-rc7 the igb driver does three things", with a permalink to the file at 0c2bc7e77f8a.
3. Submission state repeated. Accepted: it is only in the Fix row now.
4. Placeholders and privileges. Accepted: `<PF_INTERFACE>`, `<VF_NUMBER>`, `<MAC_ADDRESS>`, `<VF_INTERFACE>`, `<QUBE_NAME>`, "without the brackets", one complete example, and which commands need root.
5. "every `admin.vm.device.*` call is refused". Accepted: "It has no rule for device calls, and the policy daemon denied both PCI calls that step 1 tried."
6. Lead with the final priority; tag for finding 3. Accepted: "Priorities and corrections" starts each item with the final priority and its reason; finding 3 is `bug:low`.
7. Universal wording for xe and for two disposables. Accepted: "Unconfirmed. Source reading only." and "In the inspected path nothing waits...".
8. Internal submission policy in the functional proof. Accepted: deleted.
9. "How to reproduce" overpromises. Accepted: the sections are now "How the runs were made", say "a record, not a turnkey reproduction", name what is missing, and give the tested mainline commit.
10. Keep the structure; link file names. Accepted: every file is linked. The file sections are lists, because long link targets in table cells trip the render check.

## Gemini 4 Neon, blocking

1. Scrub notes inaccurate, `/root/e2e` left. Accepted: see GPT 8; the path is now `/root/sriov-verify`.
2. Nested-system page contradicts `00-setup.log` and `pfregs.py`; no reproduction section. Accepted. `00-setup.log` is described as the first setup attempt without VFs. The two steps outside the scripts are documented from the first pass's session record: at 13:26 UTC the PF was unbound, returned to dom0 with `xl pci-assignable-remove` and rebound, after which the kernel logged "2 VFs allocated"; before phase 2 the VFs were recreated and assigned, and `tenant-b` was switched to PV by hand. `pfregs.py` is described from its code. The outer VM boot script was added.
3. Diff scope, "finder" in names, patch file name mismatch. Accepted: see GPT 7. The diff is now `first-pass-changes-not-for-upstream.diff`, the igb script names the shipped patch file, and no published file contains "finder".
4. Evidence tiers; KSM per environment. Accepted: see GPT 6. The audit page has a KSM table for the three environments. For the verification pass's system, dom0's KSM state was read on the same boot (`ksm_run=0`, same boot ID as the policy log). For the first pass's system the dom0 value is only a fixed header line, and the pages say so.
5. D0 points. Accepted: both openers now start with the main clause; the five-identifier sentence is split; the three bullets are parallel clauses; the two fragments are full sentences; "cut the host off from"; the dangling modifier is gone; the zeugma is split.

## Gemini 4 Neon, non-blocking

1. Stacked "of the" chains. Accepted for the listed sentences, with one possessive on a non-identifier or a plain modifier ("the host's network card", "the `qvm-backup-restore` manual", "what `tenant-a` tried"). "Of" stays where the owner is an identifier, as W12 asks.
2. Self-referential and heavy subjects. Accepted for the listed sentences.
3. Terms, link text, backticks. Accepted: "qube" on the audit page for Qubes domains ("guest" stays for the Linux driver context); "The earlier advisory on paranoid restore" as link text; registers named in words; "packet sockets".
4. Framing, modality, tense. Accepted: attacker as subject, prerequisites in the lead, past tense for test results, conditional for design consequences, "takes over", I350 as an inference from shared driver code.
5. Reproduction details, counts, glob, cleanup, placeholders. Accepted: `T` and `H` explained; Python version and untested scope added; the count is ten everywhere; all-domain glob; `ip link del t1`; root noted; uppercase placeholders.
6. Review step in the model line. Accepted: "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon", to be updated if a later round adds critics.

## Gemini 4 Carbon, blocking

1. Nested-system page: reproduction and state transitions. Accepted: see Gemini 4 Neon 2. The state between the reuse run and the phase 2 script is step 6 of "How the runs were made".
2. Count, base-branch problems, CI claim. Accepted: ten problems with a "Where" column. Three are in existing code: the two in `qubes/ext/pci.py` (the diff changes `on_device_list_attached` and `_cache_get` there) and the lease on the pull request's base. The CI jobs are named and excerpted.
3. "template" for a disposable template. Accepted: "disposable template" and "disposable based on ..." throughout; bare "template" only for `debian-13-xfce` and `fedora-44-xfce`.
4. `/root/e2e`. Accepted: see Gemini 4 Neon 1.

## Gemini 4 Carbon, non-blocking

1. Keep placement, tags, scope and proof split. Kept.
2. File placement in the three reproduction sections. Accepted.
3. "a guessable VF ID". Accepted: "a VF type whose PCI vendor and device ID the backup names".
4. #1013 sentence on the igb pages. Accepted: "would automate only the last of these steps, for disposables".
5. Attacker as subject of advisory 67. Accepted.
6. Fronted frames. Accepted.
7. Self-referential subjects. Accepted.
8. Pronoun chain and fragment in advisory 66. Accepted.
9. Dangling modifier. Accepted.
10. Heavy subjects and "of" chains. Accepted for the listed sentences.
11. Five code spans. Accepted.
12. Placeholders, also in the functional proof. Accepted: that page now names the arguments in words.

## CHOICE: where the `sriov-pool` rule belongs

The critics disagree. GPT 6.3 Astra and Gemini 4 Neon prefer authorization by PCI-assignment rights. Gemini 4 Carbon argues that a qubesd feature hook should not look up policy, and prefers device assignment itself or a qrexec policy rule, or the small dom0-only check. No maintainer has spoken on authorization for this pull request; marmarek's comments of 11 December ask for a wider design that also covers other qubes. With no maintainer evidence for either side, the advisory recommends nothing. It lists three places for the rule and what was tested for each: the dom0-only check (unit-tested prototype, would also refuse management qubes), a deny rule in the restore policy (new parser check on a Qubes OS 4.3.2 dom0: `sriov-pool` denied, other features still allowed), and device assignment (not tested). The policy rule is also the page's workaround now, labelled as a parser check.

## Remaining style-check warning

One WARN per page: S6 (long sentence) on the `Models used:` line. The line's form is fixed and it must name every model of every step, so it stays.
