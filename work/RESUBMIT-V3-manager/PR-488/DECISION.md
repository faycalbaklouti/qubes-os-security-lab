# PR 488 [sec:mid]: keep the code, split the commit, rewrite the text (closed PR)

QubesOS/qubes-manager#488 "Show text from other qubes as plain text [sec:mid]". Closed without merge by marmarta at
2026-12-15T16:12:45Z ("I am not reading this dissertation, rewrite this in normal, readable, concise manner, I do not want
to read a novel."). PR head 0c8d0eab (tree d9ac6b06). Decided by Claude Opus 5.5, 16 Dec 2026. Queue as pr-keep; never
push to the closed branch.

## Owner note (C1.2)

1. Owner: the places that turn text from another qube into Qt rich text: Template.description (qvm_template_gui.py),
   TemplateInstallProgressDialog's failure path, QvmTemplateWindow's list-fetch warning, BackupVMsWindow.backup_finished()
   (backup.py), RestoreThread.run(), RestoreVMsWindow's restore-error box and update_log() (restore.py).
2. Existing helper: none for escaping; get_path_from_vm() validates paths, not display text. html.escape() from the
   standard library inside one new helper, utils.escape_for_rich_text(), with six callers.
3. Siblings: the template install dialog keeps its plain output and appends a fixed red line instead of converting the
   output to HTML.
4. Places changed: the seven places above, the helper, tests in conftest.py, test_backup.py and a new test_restore.py.

Duplication (C3.7): `html.escape(` 0 places on base, 1 on head (inside the helper); `escape_for_rich_text(` 6 call sites.

## Code: kept

Written by Claude Fable 5.2 (lane EXP-U38-FABLE-PATCH; transcript on aws2: 545 assistant messages, all claude-fable-5-2,
anthropic and ai-gateway-anthropic routes). Its patch council ended with a clean shape round on this tree (round 4: GPT 6.3
Astra, Gemini 4 Neon, Claude Opus 5.5). Non-test code +24/-13. It is what I would write.

## Commits (C4.7)

7f3095d "Show text from other qubes as plain text" (the four production files; message unchanged), 981181f "tests: show
text from other qubes as plain text" (fixtures, tests, the new file in both package lists). Same tree as the PR head.
CI on each: pylint 10.00/10; 422 then the suite passes on 981181f (log logs/ci-488-c2.log). Arms: with the fix reverted,
the four [markup] cases fail; the [no-markup] cases pass on main by design.

## Limits

No unit test for the three Template Manager places (qvm_template_gui.py imports qui, which CI doesn't install); the live
run covers them. Open #451 also adds test_restore.py; the second to land needs a rebase of that file.
