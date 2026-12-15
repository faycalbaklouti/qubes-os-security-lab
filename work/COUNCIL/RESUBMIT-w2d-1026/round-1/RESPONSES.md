# Responses, round 1 (plan), QubesOS/qubes-core-admin#1026

Author: Claude Fable 5.2. All three critics chose option B (the two `admin.property.Get` rules only) and all
three want the integration test (T1). That is the choice, recorded at the end of PLAN.md. Result of the round:
3 valid critiques, 9 blocking points. Each point is accepted (with the change) or rejected (with the reason).

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1 T0 instead of T1 | Accepted. `test_020_restore_missing_template` in `TC_00_RestoreInDispVM`, in its own `tests:` commit. It uses the existing fixture: `create_backup_vms()` makes an app qube ("custom") on a template the fixture also makes; the test backs up only that qube, removes everything, restores with `ignore_missing`, and checks the template and the private volume. The lighter variant (one dummy template and one qube made in the test) is rejected: it adds about ten lines to avoid a fixture that `test_000` and `test_010` beside it already call. The optional named disposable in the same backup is rejected too: with `Create.DispVM` still refused the restore would log an expected error in a passing test. The `default_dispvm` rule is proven by the live run. |
| B2 no `release4.3` plan, one commit | Accepted: two commits. The policy commit cherry-picks onto `release4.3` (`d092db8b`) without conflict (checked). The test commit needs the option forwarding that #959 added to `restore_backup()`, which `release4.3` lacks. |
| B3 live plan: `default_dispvm` observable, `--skip-broken`, refusals | Accepted. The run has: a probe qube tagged like the restore disposable that makes the two calls and five calls that must stay as they are; backup 1 (app qube with a missing template, plus an ordinary qube) with `--ignore-missing` and with `--skip-broken`; backup 2 (named disposable with a missing disposable template, plus the ordinary qube) with `--skip-broken` and with `--ignore-missing`; a paranoid restore with every template present; a normal restore; and the policy daemon's journal for errors. Stock, rebuilt package, stock again. |
| B4 comment line | Accepted: `## Allow checking the default templates, to replace missing ones`, in the form of the comment two lines above it. |
| N5 subject | Accepted: "Allow reading default templates in paranoid mode restore" (56 characters). |
| N6 body, trailers, title, PR text | Accepted. Both commit messages are written, without `Co-authored-by`. Title, priority tag and body are the prose step's and the judge's; FACTS.md gives them the facts, including that the maintainers labelled the issue `P: major`. |
| N7 terms | Accepted for everything public: "app qube", "template"; no "arms". |
| N8 citations | Accepted. `86c3b760`'s subject is "Adjust policy for restoring a backup using DispVM"; #959 is cited as a change marmarek merged, not as how maintainers write. |
| N9 the sentence in #1033 | Noted in push.md for the judge: edit it in place, not before 2026-12-15T13:46Z. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| B1 no test in the repository | Accepted, as above: second commit, `tests: paranoid mode restore with a missing template`. The integration test runs in a private lab dom0 (qubesd stopped), with stock policy, with the change, and with stock again. |
| N2 `Fixes` | Accepted. Our comment of 12 Dec on #8481 gets an in-place edit by the judge (push.md). |
| N3 comment wording | Accepted as proposed. |
| N4 subject | Accepted as proposed. |
| N5 body | Accepted: six lines on what fails and why, one line on why the two values are harmless to reveal. |
| N6 two wrong citations | Accepted, corrected in PLAN.md. |
| N7 title, body, priority | For the prose step and the judge (FACTS.md, push.md). |
| N8 the sentence in #1033 | As Neon N9. |

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1 scope of "what the issue reports" and of `Fixes` | Wording accepted: the reporter hit `default_template`; disposables use `default_dispvm` in the same check. `Fixes` is kept. With current packages nothing the reporter listed is refused any more once this lands: the `tag.Get` calls ended with client 4.3.36 (`c619222`), `volume.Resize` gave way to `ImportWithSize` (`86c3b760`, client `ba9b24d`), and `default_template` is this change. Two critics and the repository guide ("Write `Fixes` for a fix") point the same way. What stays unrestored in paranoid mode (named disposables, notes) is not in the issue and goes into FACTS.md as the one limitation. |
| B2 no regression test | Accepted, with the fixture's "custom" qube as proposed. |
| B3 "any call on a qube that is not being restored" | Accepted. DECISION.md now says that the calls already allowed on other qubes (`admin.vm.List`, reading `provides_network` and `template_for_dispvms`) stay allowed and nothing new is allowed on any qube. The probe makes one of each kind. |
| B4 success criterion for the missing disposable template | Accepted: the mixed backup with `--skip-broken` (the disposable is skipped by design, the ordinary qube is restored and its marker file read), plus the `--ignore-missing` run that shows what is still refused. |
| N5 placement | As done: two aligned, argument-specific rules in the existing block. |
| N6 A and C | Agreed. Creation and notes go to the tracker note; `tag.Get` is recorded there as reported in 2023 and not needed by current clients. |
| N7 wording | Accepted in PLAN.md. |
| N8 comment | Accepted in substance; I took Opus's wording because it mirrors the neighbouring comment. |
| N9 subject, one commit | Subject: Opus's wording. One commit: rejected. The policy commit has to cherry-pick alone to `release4.3`, where the test can't work; marmarek's own policy and test for this feature are separate commits (`e7332053`, `117724a7`). |
| N10 4.3 difference of the test | Accepted: stated in FACTS.md; the 4.3 live proof uses the real `qvm-backup-restore`. |
| N11 PR description | For the prose step: FACTS.md lists the abort first, the two reads, the result and the limitation. |

## Size

`git diff --shortstat`: PR today (d6f47cb4..08850ae9) 1 file, +7. After this round (54618967..d1a60c1b)
2 files, +37: the policy change is +3 (was +7), the test the critics asked for is +34. The diff grew because of
the requested test, not because of code.
