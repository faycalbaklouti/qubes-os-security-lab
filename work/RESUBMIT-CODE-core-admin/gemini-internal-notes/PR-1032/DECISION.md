# QubesOS/qubes-core-admin#1032: rewrite required (blocked on Fable writer)

Decision: **rewrite** (Option B from `PLAN.md`, unanimous across all three round-1 council critics: GPT, Gemini, Opus).

## Why rewrite (not keep)

1. Provenance rule (AGENTS.md, 14 Dec): the live PR head `7b820853` (`qubes/ext/admin.py` +8/-1, `qubes/tests/ext_admin.py` +21) carries test changes written by the `EXP-U23-ver` lane while running on `ai-gateway/gemini/gemini-4-neon` (refusal fallback), plus a `Co-authored-by: sisyphus-dev-ai` trailer.
2. Commit message: 15-line body exceeds repository norms (median 3, p90 9), conflates which qube gains permissions, omits the dom0-only restriction, and uses an `ext/admin:` prefix absent from the last 15 commits touching `qubes/ext/admin.py`.
3. Test sizing: the existing 21-line test loops over three tag names hitting the same `startswith()` and adds a redundant non-protected-tag check already covered by `test_001_derived_tags_permission`.

## Owner of the state & CG2 count

- Owner: `PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py:53`, enforced by `AdminExtension.on_tag_set_or_remove()`.
- Siblings checked: `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:228-234`, applies `tag-created-vm-with` internally without going through `admin.vm.tag.Set`, so paranoid restore still tags restored qubes `backup-restore-in-progress`); `BackupRestoreExtension.on_domain_pre_start()` (`qubes/ext/backup_restore.py:37`, blocks starting qubes tagged `backup-restore-in-progress`).
- CG2 count: `PROTECTED_TAG_PREFIXES` check: 1 place on base, 1 on head.

## Verified facts ready for the Fable writer

- Shipped policy check on stock Qubes OS 4.3.2 dom0 (`stock-non-dom0-restore-policy.log`, `e2e1-lab2-dom0`): under shipped policies (including the GUI-domain Salt formulas in `qubes-mgmt-salt-dom0-virtual-machines` `e0836d54`), `qubes.RegisterBackupLocation`, `qubes.VMShell` to an existing qube, and `qubes.VMExec` to an existing qube are all denied for non-dom0 callers. Only a custom management qube with admin-added policy rules could have attempted paranoid restore before.
- `#1010` interaction: `#1010` currently filters `PROTECTED_TAG_PREFIXES` in `on_tag_add()` and would break paranoid restore if merged unchanged with `#1032`; lane `RESUBMIT-CODE-core-admin-w2a` currently plans to withdraw `#1010`. Keep the merge constraint recorded in `FACTS.md`.
- Client follow-up (out of scope here): `qubes-core-admin-client` `qubesadmin/backup/restore.py:2186-2194` skips `created-by-`, `guivm-`, `audiovm-`, `relayvm-` on restore, not `backup-restore-`, so a paranoid restore of a backup containing a `backup-restore-*` tag will log an error when `admin.vm.tag.Set` is refused.

## What the Fable writer needs to do next

This lane fell back from `anthropic/claude-fable-5-2` to `ai-gateway/gemini/gemini-4-neon` at `out.jsonl` line 57580 (`The anthropic account is out of credit`), so under the 14 Dec rule this session did not edit submitted code or write commit messages.

A Fable 5.2 session should:
1. Check out `main` (`54618967`) in `wt-1032`, add the `"backup-restore-"` prefix to `PROTECTED_TAG_PREFIXES` in `qubes/ext/admin.py`, and add a single concise `test_002_backup_restore_tags_permission` in `TC_50_Admin` (`qubes/tests/ext_admin.py`) checking one representative tag (`backup-restore-mgmt`) across `Set` and `Remove` (denied for `"test-vm1"`, allowed for mocked `AdminVM`), leaving `test_001_derived_tags_permission` untouched.
2. Author one clean unsigned commit (author `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` trailer), with an unprefixed imperative subject (`<= 60` chars) and a 2-8 line body wrapped at 72 addressing every point in `round-1/RESPONSES.md`.
3. Run 3-arm unit tests (`tools/arms.sh`), full CI (`tools/ci-run.sh` vs `ci/main`), `release4.3` cherry-pick check, and installed-package 3-arm live verification (including `#11358` restore completion to confirm `Fixes QubesOS/qubes-issues#11358` vs bare reference, plus normal tagging with `"backup"`).
4. Run council `--kind patch` (round 2) until clean, then `--kind shape` on the exact final `HEAD^{tree}`, write `FACTS.md` and `push.md`, bundle the branch, and queue the judge item (`not_before`: now, since no human has reviewed `#1032`).
