# Round 1 (plan): responses of the author (Claude Fable 5.2)

Two critics blocked, one did not. Decision: option C for the code and option 2 (a short ticket plus the PR) for what goes where; no qubes-doc PR. It is recorded at the end of `PLAN.md`. Facts checked for these answers are in the lane dir under `plan-checks/` (`policy-without-include.log`, `validate-name.txt`, `dom0-updates.log`, `fix-commits-issue-refs.txt`).

## openai/gpt-6.3-astra

1. BLOCKING, A adds a third copy of the permission decision. **Accepted: option C.** The pillar key is read once, one loop over `ro` and `rwx` holds `file.append` in the matching branch and `file.replace` in the other, under the existing state IDs. The three grant lines exist once instead of twice.
2. BLOCKING, the cleanup cannot tell a hand-written identical rule from a generated one. **Accepted as wording.** The rule is now stated as it is: Salt removes every line in the exact form the formula writes, whoever wrote it; any other line stays. The commit body says so. No extra test: an identical line is the same bytes, so the run that removes the formula's lines is that test. Lines that differ are in the test (a commented-out copy, another qube's rule, a second interface qube's entries).
3. BLOCKING, an unset key is treated like a deliberate downgrade. **Accepted: specified, tested, and visible.** Three cases reach the same branch: the key removed, the pillar top disabled, and any value other than `ro` or `rwx`. On a new setup none of them has ever granted global permissions, and the macro already drops other pillar-driven policy when its key is unset (the `dummy-modules` lines, `qvm/template-gui.jinja:30-35`). After the fix an existing setup loses its global entries in each of them at the next state run. Each is a step in the lab run on the stock package and on the fix, and the commit body and the PR text name the loss in one sentence.
4. BLOCKING, the "after" observation was a manual deletion, and other claims have no trace here. **Accepted.** `PLAN.md` now says: on 4.3.19 both write calls succeeded; removing the stale rules by hand blocked both. Before the patch is written, the full scenario runs on the stock 4.3.19 package and on an RPM built from unmodified `main` (`e0836d5`), including the removed key and the revert followed by a new `ro` setup. Patched results come only from the installed RPM of the final tree.
5. BLOCKING, PR only conflicts with the standing rule for verified findings. **Accepted: option 2.** Evidence beyond the rule: 59 of 86 merged PRs in this repository name a qubes-issues ticket, and 15 of the 20 fix commits since 2019 do (`fix-commits-issue-refs.txt`); the `Fixes` line is what tracks the fix to `release4.3`; our own earlier pair in this repository (qubes-issues#11389 with PR #101) was labelled without objection. The ticket stays a pointer (`qubes-description-quality` D3.1): Minor bug template, the symptom in a few sentences, the PR link. It doesn't reopen or claim #11323.
6. Ownership and scope. **Agreed**, no change.
7. `file.replace`, anchored whole-line pattern, `backup: False`. **Agreed**, as planned.
8. Update note wording. **Accepted**: "After the update, apply the state again with its pillar enabled."
9. Regression coverage. **Accepted.** Added: `state.show_sls` for the three callers with `rwx`, `ro` and no key; the `admin-local-rwx` count at every step; both include files after every transition. Already planned: the dry run, the unchanged second run, other entries, owner and mode, no backup file, the live calls.
10. Audio. **Accepted in a form the lab can run.** There is no sound device in a nested lab, so the check is on policy: the decision of the installed policy engine for every Admin API service in `90-admin-default.policy`, from `sys-gui` to dom0, to itself and to a client qube that uses it for display and audio, with `rwx`, with `ro` and with no key. Expected: `ro` differs from `rwx` only in the 22 global write services. Sound itself is recorded as not tested.
11. Security classification and wording. **Accepted.** `[sec:low]` stays for the priority judge to confirm; the grounds are written with the effect ("can still create qubes and change global settings").
12. Subject and opening. **Accepted.** Subject: `Remove stale global permissions of interface qubes` (the glossary's term; `sys-gui` names the example in the text). Opening: the failed revocation, then the grounds, cause and remedy.
13. Evidence presentation. **Accepted.** The visible text has no table; one or two sentences give the result. Folds: `main`, the fix, the fix reverted, then the stock package and the `release4.3` cherry-pick, then the regression checks. Trailer lines come after the folds.
14. Documentation and removal. **Accepted as wording**: removing the qube leaves its policy entries behind, and a qube created later under that name gets them (the verification lane showed it). It stays in our tracker; no doc PR.
15. Commit and final review. **Agreed.**

## anthropic/claude-opus-5-5

1. The pillar lookup a third time; hoist it into one `set`. **Resolved by option C**, which reads the key once and also keeps the grant lines in one place.
2. `regex_escape` for the qube name. **Rejected.** `gui_common` has three callers, each passing a literal from its own state file (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`); none contains a character that is special in a regular expression outside a class. Names may contain a dot (`validate-name.txt`), but no caller passes one, and a hypothetical one would only remove more grants, never keep one. Escaping a constant three times in one pattern guards a caller that doesn't exist (`qubes-code-quality` C3.2, C3.6).
3. The audio path. **Accepted**, see GPT 10.
4. Redundant arms and the release mismatch. **Accepted.** No visible table; the reverted run is a fold; one clause says that the `release4.3` cherry-pick is the run on the matching release.
5. Sentence 1 of the PR. **Accepted in substance.** It states the failure without code names (D2.1); the key and the values come in the next sentence.
6. Security wording. **Accepted.**
7. The list of what the issue is not. **Accepted**: it stays in the lane note.
8. Term and subject. **Accepted**: "interface qube"; the subject says "global". The PR title is the commit subject plus the tag (D6 row 11), so the subject itself carries the hint: stale global permissions.
9. Ben's chat quote has no link. **Accepted**: dropped as evidence.
10. An identical hand-written line. **Accepted**, see GPT 2.
11. Fewer parts in the visible text. **Accepted**: the commit body is the explanation; verification is one or two sentences; the re-apply note is one sentence.

## ai-gateway/gemini/gemini-4-neon

1. BLOCKING, A over C. **Accepted: option C.** The #999 citation now supports C; the owning-layer references are the two linked PRs of this repository (#38, #63).
2. BLOCKING, no missing-file guard and no escaping. **Both rejected.**
   - `ignore_if_missing`: the include files are shipped by qubes-core-dom0 and named by `90-admin-default.policy`. Without one of them the policy doesn't load at all: on a copy of the lab's policy directory with `admin-global-rwx` removed, the parser raises `PolicySyntaxError 90-admin-default.policy:40: not a file` (`policy-without-include.log`). On such a system a failing state is the right report. The two existing `file.replace` states carry `onlyif: test -f` because their files exist only on some systems (`xen.cfg` on EFI installs).
   - `regex_escape`: see Opus 2.
3. BLOCKING, trailers before the folds and a three-row table. **Accepted.** Order: visible prose, folds, then `Fixes`, `Models used:` and the disclosure as the last lines. No table in the visible text.
4. BLOCKING, subject scope and repetition. **Accepted.** The subject says "global" (GPT 12). Sentence 1 states the failure in plain words; `Security grounds:` adds the attacker, the concrete effects, the limits and what was shown without repeating it; cause and fix are stated once.
5. `release4.3` clause. **Accepted.**
6. A comment on `backup: False`. **Accepted**: one line saying that policy tools list every file in `include/` (marmarta asks for the reason of a True/False, https://github.com/QubesOS/qubes-desktop-linux-menu/pull/71).
7. Tests for the three callers, the unset key, `ro` to `rwx`, package sources. **Accepted**, with one limit: the three callers are rendered with `state.show_sls` for each pillar value; the live run uses `sys-gui`, because the macro is the same code for all three. The proof records the enabled dom0 repositories, the package versions and the template. On 14 Dec the lab's dom0 has no pending update from `current`; `security-testing` offers only kernel 6.18.66-2, which the test doesn't involve (`dom0-updates.log`).
8. The `dummy-modules` precedent. **Accepted**, used in GPT 3.
9. Possessives on program names. **Accepted** for the commit body and the PR text.

## Correction after the round (2026-12-14T19:18:11Z)

Two answers above reject `regex_escape` (Opus 2, Gemini 2) because "each caller passes a literal". That is wrong. `load()` in `qvm/template.jinja` updates `defaults` in place from pillar before `gui_common(defaults.name)` runs, so `qvm:sys-gui:name` renames the qube the macro receives. Rendered in a 4.3.2 dom0 with that key set to `gui.test`: state IDs `gui.test-rpc` and `gui.test-admin-local-rwx`, file `50-gui-gui.test.policy` (`plan-checks/pillar-rename.log`). Qube names may contain a dot, and `qvm/sys-audio.sls` and `qvm/default-audiovm.sls` read the same key. **Both points are accepted:** the patch passes the name through `regex_escape` once (`{% set vmname_re = vmname|regex_escape %}`) and the test has a step with a qube named `sys.gui` next to `sys-gui`. The answer on `ignore_if_missing` stands.
