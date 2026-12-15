# EXP-U36-01-FABLE lane note

Lane host: qubes-lab-aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Model: anthropic/claude-fable-5-2 only.

guide read: qubes-core-admin 2026-12-14T20:33:28Z
guide read: qubes-core-admin-addon-whonix 2026-12-14T20:33:28Z
guide read: qubes-core-admin-addon-kicksecure 2026-12-14T20:33:28Z
family guide read: core-admin 2026-12-14T20:33:28Z
skills read: qubes-submission-council, qubes-code-quality, qubes-description-quality, qubes-maintainer-review, clear-human-communication 2026-12-14T20:33:28Z
skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, qubes-maintainer-review, clear-human-communication 2026-12-14T20:33:28Z
lane rules read: /srv/lanes/rules/{PROOF-RULES,ISSUE-FIX-RULES,CLARITY-RULES,EXP-RULES,REVIEW-RULES}.md, JUDGE-QUEUE/README.md, OPS-POST-APPLY/README.md and POST-PREJUDGE.template.md, SEC-WRITER.template.md, REMOTE-LANE-HEADER.md 2026-12-14T21:10Z

## Investigation (all read on upstream heads, fresh clones under work/)

Upstream heads read (git ls-remote, 2026-12-14 20:40Z):
- QubesOS/qubes-core-admin main a9419362d5b9acfb72f855c8037f8d7323180505 (release4.3 d092db8bd99f)
- QubesOS/qubes-core-admin-addon-whonix main cc2b3689c8e0b1f7776dd377043887e4b9302dff
- QubesOS/qubes-core-admin-addon-kicksecure main a889f1999fff7f2df297dab444fa265da4e5ffe4
- QubesOS/qubes-core-qrexec main af105736920a (tests only)

Mechanism, checked line by line on a9419362:
- qubes/__init__.py:230-281 property.__set__: fires property-pre-set, writes the value (_property_init, line 267), then fires property-set.
- qubes/events.py:170-243: a post event runs classes in reversed MRO order (base classes first), bound handlers before extension handlers inside one class.
- qubes/ext/__init__.py:90-100: an extension handler is registered on qubes.vm.LocalVM unless it names another class.
- qubes/vm/appvm.py:61-76 template_changed(): the only code that sets active_template to the old template. It is called from AppVM.on_property_set_template (appvm.py:204-209) and DispVM.on_property_set_template (dispvm.py:941-960), both bound handlers of a subclass of LocalVM.
- So on the first template change of a running qube every extension handler of property-set:template runs while active_template is still default, and the default (lambda self: self.template) already returns the new template.
- qubeswhonix/__init__.py:277-287 and qubeskicksecure/__init__.py:68-77 handle property-set:template and property-reset:active_template and call vm.features.check_with_template(), which follows active_template (qubes/features.py:193-200).
- release4.3 refuses the change on a running qube (AppVM.on_property_pre_set_template raises QubesVMNotHaltedError), so 4.3 is not affected.
- active_template cannot be set through the Admin API (qubes/ext/admin.py:37-40 PROHIBITED_PROPERTIES).

Reproduced in the repository's fixtures on unmodified main a9419362 (Fedora 41 container, Python 3.13.9, pytest 8.3.4):
an extension-style handler on LocalVM sees the new template as active_template; TC_90_AppVM.test_003_template_change_running
and TC_00_DispVM.test_007_template_change both fail with the new assertion (2 failed). Baseline before the assertion: 57 passed.

Who else is affected or could interfere (grep over the 204 audited repositories on the lab host):
- qubesd-side handlers of property-set:template outside core-admin: only the two add-ons.
- property-pre-set:template handlers outside core-admin: none. Inside: DispVM (refuses auto_cleanup disposables that run), DVMTemplateMixin (returns in every branch).
- Clients: qui/tray/domains.py reacts to property-set:template, property-set:active_template and property-reset:active_template by re-reading (update_template()); qubesadmin drops its cache on every property-set/-reset event.

Maintainer evidence, QubesOS/qubes-core-admin#870 review (gh/out/pr870-reviewcomments-1.json):
- marmarek, discussion_r4243553793: "maybe for now it's enough to ensure `active_template` is set before `template`? In that case, unfortunate crash would at most mean non-default `active_template` with value still equal to `template`."
- ben-grande, discussion_r4247641187: "I don't find a good place to write this. Placting it at `qubes.property` right after `instance._proprety_init(self, value)` seems wrong. Writing a temporary internal attribute on `property-pre-set:template` might do the job, but then to use it, `property-set:template` would have to work."
- marmarek, discussion_r4247854531: "domain-load handler should ensure a halted domain has default value for active_template property - maybe it should check that too, not only compare value itself?"
- Marek's merge commits in qubes-core-admin copy the PR description (git show fc18049a, 3f2b24e0), so a Fixes line in the PR text reaches history.

Duplicate recheck: gh/DUPCHECK.md (no duplicate; 80 items read, 3 PR lists). Our own: tracker docs/submissions.md, JUDGE-QUEUE items/claimed/done/held, GITHUB-SNAPSHOT INDEX (238 items, 20:22Z): nothing covers it. Our open PRs #1000, #1015, #1025 touch qubes/vm/dispvm.py far from the template handlers (lines 20-23, 418, 593-616).

## Owner note (C1.2)
1. Owner: template_changed() in qubes/vm/appvm.py owns active_template of a running qube (qubesd, dom0; the change enters through admin.vm.property.Set+template). apply_deferred_template() resets it at shutdown and load.
2. Existing pieces reused: the property-pre-set:template event (DispVM already has a handler), template_changed() itself, the shared test helper defer_tpl() in qubes/tests/vm/appvm.py (used by TC_90_AppVM.test_003 and TC_00_DispVM.test_007).
3. Siblings: AppVM and DispVM share template_changed(); auto_cleanup disposables refuse the change while running; the add-ons consume property-set:template and property-reset:active_template.
4. Places this patch will change: qubes/vm/appvm.py, qubes/vm/dispvm.py (one call in the existing pre-set handler), qubes/tests/vm/appvm.py (defer_tpl).

## Must keep working (C1.5), each checked before and after on the live system
- Halted qube, template changed: tags follow the new template at once (Whonix to Fedora and Fedora to Whonix).
- Running qube, template changed: template shows the new value, active_template the old one, storage untouched; after shutdown the new template is active, tags follow it, the qube starts from the new template.
- Running qube, template changed and changed back: active_template is default again, tags unchanged.
- Running qube, template changed twice (A to B to C): active_template stays A.
- Named disposable (not auto_cleanup): same as an app qube. Unnamed disposable: still refuses the change while running.
- Disposable template with a running disposable: change still accepted and deferred.
- qubesd restart with a deferred change pending on a running qube: active_template survives (saved in qubes.xml).
- Clients: qvm-prefs shows both properties; qvm-ls works.

## Model record
- Until 2026-12-14T22:24:32Z: every turn of this lane ran on anthropic/claude-fable-5-2 (transcript out.jsonl, 76 assistant messages at 21:4xZ, all Fable). Written by Fable 5.2: PLAN.md, CONTEXT-plan.md, round-1 RESPONSES.md, the patch (commit tree a33f226e161027c986002755a4aa6d3627ea888a, commit message), the unit tests, the lab scripts, the stock and patched live runs.
- 2026-12-14T22:24:00Z: after provider errors the retry engine moved the session to ai-gateway-anthropic/claude-fable-5-2 (two failed requests), then to anthropic/claude-opus-5-5. Exactly one Opus 5.5 turn did work (transcript attempt-1/out.jsonl, 22:24:00Z): it wrote the paragraph above this one, ran swap-to-main.sh and started arm-3-reverted.sh of the first run (the script is arm-2 with two labels changed). At 22:26:40Z the session was back on anthropic/claude-fable-5-2. No Opus turn wrote or changed code, the commit message or any text meant for posting.
- Attempts 2 to 5 (14 Dec 22:34Z to 15 Dec 07:34Z) ran on Fable 5.2 only and ended in provider errors before changing any file.
- Model mix of the whole lane up to the resume (scripts/modelmix.py): anthropic/claude-fable-5-2 255 messages, ai-gateway-anthropic/claude-fable-5-2 47, anthropic/claude-opus-5-5 12 (11 of them failed requests), ai-gateway-anthropic/claude-opus-5-5 1 (failed). No Gemini message.
- Other lanes (their transcripts): EXP-U36 (finding) Claude Fable 5.2 116, Gemini 4 Neon 34, Gemini 4 Carbon 51; EXP-U36-ver (verification) GPT 6.3 Astra 56, Gemini 4 Neon 47, Gemini 4 Carbon 13.

## Resume, 2026-12-15 (session 01a2790e, anthropic/claude-fable-5-2)

skills read again: qubes-submission-council, qubes-code-quality, qubes-description-quality (with templates.md and security-writing.md), qubes-maintainer-review, clear-human-communication 2026-12-15T09:43Z
guide read: qubes-core-admin 2026-12-15T09:42Z
family guide read: core-admin 2026-12-15T09:42Z
lane rules read again: PROOF-RULES, EXP-RULES, JUDGE-QUEUE/README.md, OPS-POST-APPLY/README.md, POST-PREJUDGE.template.md 2026-12-15T09:55Z

What I found at 09:36Z:
- First-run lab VM (aws3, overlay on an NBD export from aws4, dom0 boot_id ca2bc4c4): paused by QEMU with io-error/nospace since 03:20Z (the host disk had filled up). Its logs were complete on aws3: stock, patched and reverted arms (22:09Z to 22:32Z). Copied to lab/aws3-copy/, then the VM, the mux unit and /srv/e2e/u36f on aws3 were removed, and the NBD export on aws4 stopped (scripts/teardown-aws3.sh, scripts/aws4-nbd-stop.sh).
- The reverted arm of the first run was started by the one Opus 5.5 turn, so the whole live sequence is run again here under Fable 5.2 only.
- Upstream main moved from a9419362 to fb2b66d8 (one commit, qubes/tests/integ/misc.py only). The fix is rebased: commit 02e01cde65636af7fa705b6eee5bde6fd0b4199d, tree 38f107f496626a5c92541174a4bcc3f8f54e8b49, the same diff (git range-diff: equal). Add-on heads unchanged (cc2b3689, a889f199).

Second run (aws4, fresh overlay of base-r44dev-20261214.qcow2, lab name u36f, dom0 boot_id 6017e654-9932-4833-b107-ce10721d6aaf, host KSM on, dom0 KSM off):
- 09:46Z to 09:51Z: stock arm with the first run's script. After replacing timestamps, disposable names and the boot ID it is identical to the first run's stock arm (lab/aws4/first-script/arm-1-stock.log).
- Scripts for the full sequence: lab/run2/ (the first run's script plus B1b a value that is not a template, C2b a second change while running, G a disposable template with a running named disposable; labels name fb2b66d8). Packages rebuilt from fb2b66d8 (main, sha256 47960964...) and 02e01cde (fix, sha256 1c43a9f1...); the first run's packages are kept in work/rpms/run1-*.
- Chain started 09:57Z: scripts/run-chain.sh (stock, swap, patched, swap, reverted); logs in aws4:/srv/e2e/u36f/out, copied to lab/aws4/out.

Unit test, three arms on the new base (scripts/unit-arms.sh, logs work/ci-logs/unit-arms/, command ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py):
- main fb2b66d8 unchanged: 42 passed.
- main with the changed test file (tree 220e1800): 2 failed (TC_90_AppVM.test_003_template_change_running, TC_00_DispVM.test_007_template_change), 40 passed.
- the fix (tree 38f107f4): 42 passed.
- the fix with qubes/vm/appvm.py and qubes/vm/dispvm.py reverted (tree 220e1800): 2 failed, 40 passed.

Pre-set handlers that can match the template property on fb2b66d8 (git grep): AppVM (new), DispVM, DVMTemplateMixin (returns in every branch); the "*" handlers are the Admin API event dispatchers, added per instance. The add-ons register none. VMProperty.__set__ (qubes/vm/__init__.py:731-767) refuses a missing qube or a wrong class before any event fires.

## Resume, 2026-12-15 10:19Z (session 01a27936, anthropic/claude-opus-5-5)

The writer gate moved this lane from Fable 5.2 to Opus 5.5 at 10:19:14Z (family.note); every turn of this session ran on anthropic/claude-opus-5-5 (scripts/modelmix.py: out.jsonl only Opus 5.5). No Gemini turn in this lane at any time.

skills read: qubes-submission-council, qubes-description-quality (SKILL.md, templates.md, security-writing.md), clear-human-communication, qubes-code-quality (C4 to C8), qubes-maintainer-review (0b) 2026-12-15T10:35Z
guide read: qubes-core-admin 2026-12-15T10:36Z
lane rules read: PROOF-RULES, JUDGE-QUEUE README, OPS-POST-APPLY README, POST-PREJUDGE template 2026-12-15T10:38Z

State found at 10:20Z: the 09:57Z chain on aws4 (nohup run-chain.sh) was in the reverted arm; overlay VM qubes-u36f (qemu pid 3053485) running; nothing left on aws3 (no /srv/e2e/u36f, no unit, no qemu); no NBD export on aws4.

- Chain done 10:22:35Z: stock, swap, patched, swap, reverted all rc=0 (lab/aws4/out-run2/chain.step). Reverted log equals stock log after normalizing timestamps and disposable names (lab/compare-arms.sh): only the run label and package release differ.
- Patched G3: first qvm-shutdown of test-disp2 took 81 s and retried once (journal: Begin shutting down 10:12:18 and 10:13:18, halted 10:13:39; the guest was still sending qubes.Notifications). Section G repeated alone with the fix (swap-to-fix-2.sh, arm-2g-repeat.sh, 10:27:52Z to 10:29:56Z): shutdowns 12 s and 8 s, no retry, disposable boots Debian.
- Teardown 10:31:10Z on aws4 (teardown-aws3.sh run as /tmp/teardown-u36f.sh, then removed): dom0-mux@u36f inactive, qemu 3053485 stopped, /srv/e2e/u36f removed, no u36f process left, CAPACITY OK 4/5.
- Installed files equal upstream main (sha256): qubes/vm/appvm.py 4638f4d5 (core-admin fb2b66d8), qubeswhonix/__init__.py 63521d54 (whonix cc2b3689), qubeskicksecure/__init__.py 4be2b3d8 (kicksecure a889f199). Repos: current enabled, current-testing/security-testing/unstable disabled.
- Upstream heads re-read 10:25Z (git ls-remote): core-admin main fb2b66d8, release4.3 d092db8b, whonix cc2b3689, kicksecure a889f199. core-admin#919 (deferred halted disposables) is merged in the base (0f4b0adb).
- Duplicate recheck 10:44Z (anonymous search API, gh/out4): nothing new since 14 Dec 20:59Z; the PR-list calls hit the anonymous rate limit, the org searches for active_template, "deferred template" and anon-vm+template updated since 14 Dec cover new items.
- Unit and CI on the current base (work/ci-logs/unit-arms, base2, fix2, run 09:53Z by Fable 5.2): 42 passed / 2 failed / 42 passed / 2 failed; full suite 14 failed, 1073 passed, 125 skipped, 3 xfailed, 36 errors on both, same 50 tests (missing mkfs.btrfs/xfs/ext4 and loop devices in the container); black, pylint 10.00, mypy clean on both.

Texts (Opus 5.5): texts/*.prose.md, built into issue.md and pr.md by scripts/build-texts.py (folds pasted verbatim from the logs). Commit message revised by Opus 5.5 on the unchanged tree: ship commit 3f18bee6 (message ends "Fixes QubesOS/qubes-issues#ISSUE_NUMBER"), tested commit 02e01cde, tree 38f107f496626a5c92541174a4bcc3f8f54e8b49 for both. fix.bundle (prerequisite fb2b66d8) and fix.patch hold 3f18bee6. finalize.sh (proof <permalink>, then issue <N>) tested on scratch copies: refuses issue before proof, rejects a malformed link, keeps the tree, bundle verifies, refuses a second run.

Council round 2 (prose, 11:01Z to 11:16Z): blocking, GPT 6.3 Astra 4, Gemini 4 Neon 4, third slot booked as Fable 5.2 ran on Opus 5.5 (2). All chose option A and [sec:low]; no functional defect in the patch. Answered in round-2/RESPONSES.md; round 3 started 11:3xZ.

Round 4, first start (11:56Z): stopped by the author about two minutes in, before any critic answered, to make the commands in the folds exact (QUBES_TEST_SKIP_DEP=1 and the qrexec PYTHONPATH as run, mypy output with its blank lines). Its SUMMARY said:
    # Council EXP-U36-01-FABLE, round 4 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5
    
    | critic | state | blocking points | verdict | time |
    |---|---|---|---|---|
    | openai/gpt-6.3-astra (actual: gpt-6.3-astra) | failed or refused (no agent_end) | 0 | - | 96 s |
    | ai-gateway/gemini/gemini-4-neon (actual: gemini/gemini-4-neon) | failed or refused (no agent_end) | 0 | - | 96 s |
    | ai-gateway/gemini/gemini-4-carbon (actual: gemini/gemini-4-carbon) | failed or refused (no agent_end) | 0 | - | 96 s |
    
    RESULT: incomplete (0 valid critiques, 0 blocking points)
    
    Next step for the author: answer every BLOCKING and NON-BLOCKING point in RESPONSES.md in this folder (fixed in the owner, fixed with a new branch only if reproduced, out of scope as its own tracker item, or rejected with the reason and its evidence), revise, and run the next round.
The folder was cleared (here and in the lab host's COUNCIL copy) and round 4 restarted on the final texts; no critique was lost.

## Rounds 3 to 6 and packaging (15 Dec, anthropic/claude-opus-5-5, short retries on ai-gateway-anthropic/claude-opus-5-5, the same model)

- The JS kernel of this session restarted twice (about 11:17Z and 13:30Z, idle park); helpers were re-created, no file or job was lost.
- Round 3 (prose, 11:20Z to 11:36Z): blocking 8 (GPT 6.3 Astra 4, Gemini 4 Neon 2, Gemini 4 Carbon 2; the Fable slot ran on Claude Fable 5.1 and failed). Answered in round-3/RESPONSES.md: direction-neutral tag wording (tags follow the new template at shutdown), the OpenURL/OpenInVM paragraph removed from the visible issue (it overstated the policy scope and misquoted the comment), runs not conflated, internal checkout paths removed.
- Unit tests re-run 11:5xZ with neutral directory names (scripts/unit-checkouts.sh, work/ci-logs/unit/): main 42 passed (tree a3396fc5), main with only the test change 2 failed / 40 passed (220e1800), the fix 42 passed (38f107f4), the fix with appvm.py and dispvm.py of main 2 failed / 40 passed (220e1800). Same as the 09:53Z runs. The old worktrees wt-arm1 and wt-arm3 were removed.
- Round 4 (prose): a first start at 11:56Z was stopped before any critic answered; restarted 12:12Z, blocking 4 (GPT 3, Neon 1; Carbon timed out). Answered in round-4/RESPONSES.md: the issue fold carries the complete stock log, the excerpt is marked, the causes of the container failures are stated per test, the 81 s figure links to the journal.
- Full-suite failures checked test by test (50 tests, 50 sections, both trees): 37 missing mkfs.btrfs/ext4/xfs, 4 create-snapshot "Failed to find an unused loop device", 9 FileExistsError (/var/tmp/test-reflink-units-on-btrfs 6, /var/tmp/test-varlibqubes 3).
- G3 journal: logs/live/g3-journal.txt in the proof folder is copied verbatim from this session's tool result of 10:26:38Z (journalctl through the run's ssh connection, before teardown); its header says so.
- Round 5 (shape, author Claude Fable 5.2, 12:08Z to 12:21Z): clean, ship from GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (the Opus 5.5 slot returned nothing). TREE.txt: 38f107f496626a5c92541174a4bcc3f8f54e8b49.
- Commit head after the last message change: 539b9d4032a9e29577b427add086c0d3bd8581c2, tree 38f107f4, base fb2b66d8. Its bundle is fix-unfinalized.bundle; finalize.sh issue writes fix.bundle, so post_apply holds the PR item until the issue number is filled (post_apply's placeholder check doesn't know ISSUE_NUMBER). Tested on scratch copies: refuses before the proof link, keeps the tree, no placeholder left, refuses a second run; body after filling 64,694 characters (64,708 UTF-8 bytes).
- Round 6 (arbiter, prose): started 13:37Z.

- Round 7, first start (13:55Z): council.py stopped at startup because its context file round-6/RESPONSES.md didn't exist yet; no critic ran. The empty round-7 folder was removed (it never reached the lab host) and round 7 restarted after RESPONSES.md was written.

- Round 6 (arbiter, 13:37Z to 13:52Z): clean, 0 blocking (GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon "ready", Carbon timed out). Its wording points were applied (round-6/RESPONSES.md): "first switches", the gui-events-max-delay sentence, the E and G fold sentences, the pronoun in the reproduction sentence, "Both helpers".
- Round 7 (confirmation on the final bytes, restarted 13:57Z, done 14:12Z): clean, 0 blocking, both "ready" (GPT 6.3 Astra, Gemini 4 Neon; Carbon timed out). Its inputs are byte-identical to the queued files; nothing changed after it. Answers in round-7/RESPONSES.md.
- Final finalize.sh scratch test on the exact files: no token left, 17 links into the proof folder, PR body 64,709 characters (64,723 UTF-8 bytes), LF only.
