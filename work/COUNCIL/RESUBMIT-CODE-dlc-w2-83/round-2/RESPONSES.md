# Responses to plan round 2 of COUNCIL/RESUBMIT-CODE-dlc-w2-83

Written 2026-12-16 by lane RESUBMIT-V3-desktop-linux-common (Claude Opus 5.5; transcript /srv/lanes/RESUBMIT-V3-desktop-linux-common/out.jsonl on aws2).
Lane RESUBMIT-CODE-desktop-linux-common-w2 ran this round on 15 Dec and left no RESPONSES.md, and its transcript is
missing. The pre-judge held PR-83 for that. This file answers every round-2 point against the branch that ships now:
fix commit 37488048 (tree 3718339e), test commit c562cfca (tree 7a92541d), both written again in this lane's session.

Outcomes: fixed (changed in the branch or text), already met (the shipped branch or text does it), out of scope
(own tracker item), rejected (reason and evidence).

The plan choice (option B, one early return in `update_appmenus()`) is unchanged. All three critics chose B.

## ai-gateway/gemini/gemini-4-carbon

1. PR text placement plan. Already met. The body is written by prose_writer.py from FACTS.md, and the 15 Dec rules
   fix its shape: what and why first, the bold Testing and verification fold, one table fold, the disclosure sentence
   last. The old force-push history and the shadowed `provides_network` handler are not in it (FACTS.md "Limits").
   The `Models used:` line is replaced by the one-sentence disclosure (user, 15 Dec).
2. Framing as fewer update calls, not a speed-up; KSM; separate GUI qube untested. Already met. FACTS.md and the body
   state the counts as the result and say "no measurable time difference". The body doesn't mention KSM. The fold
   says a separate GUI qube wasn't tested, and so does the proof page under "Not covered". The `[perf:mid]` tag stays
   because the change removes calls into the GUI qube on every disposable start; it is not a timing claim.
3. Dangling "Checked live (below)" and the App Menu capture. Fixed in the shipped records. The disposable template with
   `default-menu-items` and no `menu-items` is its own row in the proof table, run in every arm. No App Menu capture
   is published; the proof page says so under "Not covered", and the template's 5 menu files were checked on disk.
4. Unit test lets a mutant without the `vm.klass` check pass; lint the extension. Fixed. The new test (commit c562cfca)
   calls `update_appmenus()` for an app qube `TestVM` that has no `auto_cleanup` attribute, so the mutant raises
   `AttributeError` (logged in ci-mut-noklass.log). The CI image also ran `pylint --disable=all --enable=E,W
   qubesappmenusext` on main and on the branch: the same messages on both, only the line of the pre-existing E0102
   (`provides_network` handler, own tracker note) moved down 3 lines.
5. "unnamed disposable". Already met in the commit messages ("disposables with auto_cleanup set"). The body says
   "unnamed disposable" once, in the table, next to "named disposable", because the pair is how a maintainer tells the
   two cases apart; the rest of the text uses the glossary noun "disposable".
6. "TemplateVMs", "app menu". Already met in the body ("template clones", no "app menu"). The proof page keeps
   "TemplateVM clone" as the name of a test case that matches the log lines; it isn't prose a maintainer must parse.
7. Semicolon-chained plan sentences. Already met: these were plan sentences. The commit messages and the body pass
   style-check with 0 FAIL; the body's two WARNs are answered in SUMMARY.md.
8. Pronoun "one" and stacked identifiers. Already met: that sentence isn't in any shipped text.
9. Inanimate possessives. Already met for the commit messages. "the template's default-menu-items" in commit 1 names
   the feature's owner in the shortest form; style-check passes it.

## ai-gateway/gemini/gemini-4-neon

1. Test has no non-DispVM stand-in; use `asyncio.run`. First part fixed, second rejected. The test now runs
   `update_appmenus()` for a disposable with auto_cleanup, a named disposable and an app qube without
   `auto_cleanup`, and needs no mock. It keeps a private loop (`new_event_loop()`, `run_until_complete()`, closed by
   `addCleanup`) instead of `asyncio.run()`: setup.py lists `qubesappmenus.tests:list_tests` under
   `qubes.tests.extra`, so the test also runs inside core-admin's test process. `asyncio.run()` sets the thread's
   loop to None when it ends, and `QubesTestCase.setUp()` (qubes/tests/__init__.py:515-523 at 2f4ebb5d) then makes a
   new loop while the libvirt event implementation stays registered once, on the first loop. A private loop leaves
   the thread's loop alone.
2. Restart qubesd after each install. Already met. `inst()` in the run scripts restarts qubesd and waits for it after
   every RPM install, including the restore of the signed 4.3.1 packages, and logs the digest of the installed
   `qubesappmenusext/__init__.py`, so each arm shows which module qubesd loaded.
3. App Menu check of a running disposable; record untested scope. Partly met, the rest rejected. The run starts
   disposables of both disposable templates in every arm and records their menu files and the template's 5 files on
   disk. Launching an application from the App Menu wasn't done: the change only drops update requests for a qube
   that qvm-appmenus gives no menus to, and the template's menu files that the App Menu reads are byte-identical in
   every arm. The untested scope (separate GUI qube, release4.3, no screen capture) is stated in the fold and on the
   proof page. KDE `kbuildsycoca` is not touched by this change.
4. Terminology and sentence issues in plan prose. Already met in the shipped texts (see Carbon 5 to 7).
5. Downstream commit and body constraints. Fixed per the 15 Dec rules, which replace "one amended commit": the fix and
   the test are separate commits (tests never in the fix commit), with no co-author trailer. The body follows Carbon 1.

## openai/gpt-6.3-astra

1. Queue coverage: moving the guard below the queue branch would pass the test. Fixed. The test now uses a stopped
   GUI qube and checks its `menu-update-pending-for` feature: it must list the named disposable and the app qube, and
   not the disposable with auto_cleanup. The mutant with the guard moved below the queue branch fails
   (ci-mut-belowqueue.log), and so do the fix reverted and the mutant without the `auto_cleanup` check.
2. "Nothing reads that feature"; verify that qvm-sync-appmenus stores files. Fixed in the shipped records. FACTS.md says
   the App Menu lists the disposable under its template, and that `qvm-appmenus --get-whitelist <disposable>` would
   show the empty `menu-items` (not checked live). The run logs, for a running disposable, how many files
   qvm-sync-appmenus stored in `apps.templates` and `apps.tempicons` before checking that its folder is removed.
3. Planned checks presented as results. Fixed: FACTS.md and the proof page only report results from the logs.
4. Performance evidence. Already met: counts are the main result; the timing note names the path (`qvm-run -p
   --dispvm`, created disposable), the run count per arm and says the ranges overlap, and no speed-up is claimed.
5. Terminology and mechanism sentence. Already met: the body opens with "qubesd waits for the GUI qube to update its
   menus before starting it", and uses "disposable" and "template".
6. Design evidence. Fixed: the plan cites #59 (reuse) and the guide; the Matrix remark is context, not evidence. The
   body says only "One shared check replaces five handler guards" and the merge result with #81, which a maintainer
   can check against the open PR; council history stays internal.
