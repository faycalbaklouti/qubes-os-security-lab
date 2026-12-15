# Responses, council round 1 (plan), EXP-U45-02-FABLE

Author of these responses and of everything written after round 1: anthropic/claude-opus-5-5 (writer gate at 10:26 UTC: Fable 5.2 and Fable 5.1 unavailable). The round 1 plan and the first commit 6eb4e5c were written by anthropic/claude-fable-5-1.

Decision: option A, `qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}`, no `default_target=`, plus one assertion in `tests/verify-split-gpg.yml`. Astra and Gemini chose A, Opus chose A2; the reasons are under O-CHOICE.

Outcomes: accepted (with the change) or rejected (with the reason and evidence). Plan-round points have no code yet, so "fixed in the owner" or "new branch" don't apply.

## openai/gpt-6.3-astra

- A-B1 (keyring start state) accepted. Every arm starts with the signer key deleted from the vault and `gpg --list-keys <fpr>` returning 2 in the vault; the fingerprint is recorded. The patched arm records cancel (key still absent, `work` still NO_PUBKEY) and accept (key present, `work` GOODSIG) as two separate states.
- A-B2 (documented command vs `@default`) accepted. The import runs as `qubes-gpg-import-key` in a login shell in `personal`, so `QUBES_GPG_DOMAIN=@default` comes from `/etc/profile.d/qubes-gpg.sh` shipped by qubes-gpg-split 2.0.87 (the same file `verify-split-gpg.yml` already asserts). dom0's qrexec log line for each call is recorded, and the rule that matched (file and line) is printed with qrexec's own `FilePolicy` evaluation. A call that names the vault (`QUBES_GPG_DOMAIN=vault-gpg`, the docs example) matches no rule of this collection before or after the change; that goes in the proof's policy table, not the PR.
- A-B3 (grounds conflate precondition and demonstration) accepted. Precondition: a client qube configured by this playbook. The second client is the demonstrated consequence, and the limit is stated: gpg reports the imported key with unknown validity and prints its "not certified" warning; `git verify-commit` still exits 0 by default. `[sec:low]` stays provisional for the priority judge.
- A-N1 accepted: only the import action changes.
- A-N2 accepted: the assertion matches the complete rendered rule as a substring, the form `verify-split-ssh.yml` uses for its policy lines.
- A-N3 accepted: `tests/test.yml` then `tests/cleanup.yml` with `fedora-44-xfce` and prefix `ci`, `yamllint .`, `ansible-lint` and the shellcheck selection on `main` and on the branch, upstream SHA and package versions recorded.
- A-N4 accepted: the plan no longer says the docs caveat applies only with several vaults (quote in PLAN.md).
- A-N5 accepted: the unsupported attributions are gone. C3.1 and C3.2 are cited as skill rules, PR #1 (ben-grande, discussion_r3300342333) only for the `@default` + `target=` routing.
- A-N6 accepted for the texts: they open with the compromised client; the release history appears only as "Qubes OS ships no rule for this service", which the dom0 spec comment and a live policy evaluation back.
- A-N7 accepted: no finder or verifier wording in any text; model names only in the `Models used:` line.
- A-N8 accepted: the patched arm upgrades the package and runs the playbook again, which rewrites the policy file. The PR says in one clause that existing setups change when the playbook runs again.
- A-N9 accepted: repeated at 10:40 UTC (repository: 4 PRs, no issues, none on key import; open PR #4 touches no split-GPG file; our submissions, queue and ACTIONS.md: only the earlier held item this lane replaces). No `Fixes` line; qubes-issues#11398 is not referenced.
- A-N10 accepted except signing: the judge signs at submission (code skill C5.4; lane commits are unsigned by the brief). Subject kept as `split_gpg: ask before a client imports keys into the vault` (57 characters), which says who imports; tag only on the PR title; one screenshot, KSM only in the proof README, disclosure lines last.
- A-CHOICE A: agreed.

## ai-gateway/gemini/gemini-4-neon

- G-B1 accepted: A is chosen before code; the plan's A2 text is corrected (`default_target=` is documented for `qubes.Gpg`, and its first caveat is careless acceptance); only the A prompt is captured.
- G-B2 accepted: the "one-line fix" remark is marmarta's on QubesOS/qubes-desktop-linux-manager#362, the repository guide has no "1-5 line fixes" claim, and every cited preference has its link in PLAN.md.
- G-B3 accepted: the grounds say any configured client can change the vault keyring without consent; the cross-client result is what was shown; the limit is unknown validity and no secret-key exposure.
- G-B4 accepted: one full-screen screenshot of the patched prompt with one line under it; no lab, KSM or rejected-option material in the PR or its folds; folds per run with role names; subject 57 characters.
- G-B5 accepted: CI deploy and cleanup commands, shellcheck selection, three arms of the new assertion through `tests/test.yml`, and `qubes-policy-lint` on the rendered file.
- G-N1 accepted: one opening paragraph with the compromised client as subject and the four grounds.
- G-N2 accepted: the commit body gives the reason (no vault-side confirmation) and one sentence on leaving out `default_target=`. A `split_gpg:` prefix warning from the checker, if any, is answered from the guide (section 5, three `split_gpg:` commits).
- G-N3 partly accepted: the line stays under 120 columns with the folded `>-` scalar, and the assertion gets its own task named for what it checks. No `fail_msg`: none of the policy assertions in `verify-split-gpg.yml` or `verify-split-ssh.yml` has one, the guide's `fail_msg` row is about input variables, and Ansible prints the failed condition.
- G-N4 partly accepted: two files change; `version`, `rel` and `galaxy.yml` stay untouched; the halted-vault case is covered because the playbook shuts the vault down, so the first prompted import starts it. Multi-vault rendering rejected as a separate run: the change is inside the per-client loop of the per-vault file and touches neither loop.
- G-N5 accepted: option C's wording is corrected in PLAN.md.
- G-N6 accepted for the texts (D0 checks run with the style checker).
- G-CHOICE A: agreed.

## anthropic/claude-opus-5-5

- O-B1 accepted. The `work` verify run records the full status output (GOODSIG, VALIDSIG, TRUST_*), the grounds name the validity level, and one real consumer is run: `git verify-commit` in `work` with `gpg.program=qubes-gpg-client-wrapper`, as the split GPG docs configure git. If git rejects the signature, the kind goes back to the judge as `bug` and the item stays in the tracker.
- O-N1 accepted (see A-N5); ben's comment is linked for the routing only.
- O-N2 accepted: the Global Config claim is dropped from the plan.
- O-N3 accepted: in the patched arm the accepted import runs through `qubes-gpg-client-wrapper --import` (which execs `qubes-gpg-import-key`), and the cancelled one through `qubes-gpg-import-key`, so both client paths meet the prompt.
- O-N4 partly accepted: the guide's exact deploy command is used. The assertion stays in its own task, because the existing task is named "allows client to vault"; a substring of the full rule is the sibling file's idiom, and no test in the repository uses `search()`.
- O-N5 accepted: KSM and lab type only in the proof README, qubes named by role.
- O-N6 accepted: form A chosen now, one screenshot of the after prompt; the before state is a folded trace.
- O-N7 accepted: `[sec:low]` is provisional for the skeptical judge.
- O-N8 accepted for the texts.
- O-N9 accepted: subject as proposed; body gives cause, why `ask`, the test; no issue line.
- O-N10 accepted: commit body reused, grounds and one verification sentence added, folds, then the model line and the disclosure.
- O-CHOICE A2 rejected. The split GPG documentation, which the project maintains, warns about exactly this kind of preselection: "because this makes it easier to accept Split GPG's qrexec authorization prompts, it may decrease security if the user is not careful in reviewing presented prompts" (https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html). The prompt upstream shipped for this service (`$anyvm $anyvm ask`, R4.0/4.1) also opened with an empty target, and andrewdavidwong answered a report of it with "This looks like normal, expected behavior" (QubesOS/qubes-issues#4675). An empty target with OK disabled until the vault is picked fits a rare operation that a compromised client can start without the user asking for it. The cost is one extra selection per import. Two of three critics chose A as well.
