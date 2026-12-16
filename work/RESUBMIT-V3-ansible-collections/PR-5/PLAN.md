# PLAN: QubesOS/qubes-ansible-collections#5, rework to the 15 Dec standards

## Problem

The split GPG playbook writes `qubes.GpgImportKey * <client> @default allow target=<vault>`, so any configured client can add a key to the vault keyring with no prompt in dom0. Qubes OS itself ships no rule for that call (denied). The open PR changes `allow` to `ask`, but its single commit mixes the fix and the test, its code came from a lane with no readable transcript, and its body is 64,365 characters of full logs.

## Code options

A. Keep the behaviour of the open PR: `allow` becomes `ask` on the import line, `target=` stays, no `default_target=`, `qubes.Gpg` unchanged. Write the lines again in this lane and split them into two commits:
   1. `split_gpg: ask before a client imports keys into the vault`: the template line, and a message saying what was wrong and why this rule.
   2. `split_gpg: test that the policy asks before key import`: one `ansible.builtin.assert` task in the existing dom0 policy play of `tests/verify-split-gpg.yml`, reusing its `_gpg_policy` slurp. It needs the fix, so it comes after it.
   The final tree stays `0713fb8d` (the tree of the published end-to-end runs).
B. Drop the import line, so imports are denied as on a stock Qubes OS 4.2+ system.
C. Add a variable that picks `allow` or `ask` for imports, like `split_ssh`'s `policy`.

Trade-offs: A is a one-word change in the only place that grants the call (`git grep GpgImportKey`: 1 hit), and the import keeps working with a confirmation. B is just as small but removes a feature that `qubes-gpg-import-key(1)` documents ("This will cause a prompt in dom0 to confirm the import before proceeding."). C adds machinery nobody asked for (code skill C3.2), and its default would still have to be chosen.

Maintainers' preference: A. Evidence: marmarek's man page above; split GPG's own `qubes.GpgImportKey.policy` is `$anyvm $anyvm ask` (packaged until Qubes OS 4.1, `rpm_spec/gpg-split-dom0.spec.in`); Global Config manages only `qubes.Gpg` (qubes-desktop-linux-manager `global_config.py:429`); the repository's own `split_ssh` README lists `ask` as a valid action.

Commit prefix: `split_gpg:` for both. The log has three `split_gpg:` subjects. Test changes upstream ride in the feature commit (`15f86a0`, `f915211`), and `ci:` is used for `.gitlab-ci.yml` work.

## Verification plan

- Per commit, the CI lint commands: `yamllint .`, `ansible-lint`, and the shellcheck selection of the `.shellcheck` job.
- Per commit, `make install DESTDIR=...`, compared with the install of tree `0713fb8d`: the fix commit and the final commit must ship identical files, and they must differ from `main` only on the template line.
- Template-level arms of the new check: render `split-gpg.policy.j2` with the test variables and run the dom0 policy play of `tests/verify-split-gpg.yml` on the rendered file, for `main` plus the test (expect a failure at the new assert), the fix commit (the existing asserts pass) and the final commit (all pass).
- No new live run: the shipped files equal those of the published end-to-end runs (stock, patched with cancel and accept, reverted, normal use, and the CI check on trees `4bbdb207` and `0713fb8d`).

## Text options (body; title unchanged, kind `[sec:low]` unchanged)

T1. Visible text: what breaks for the user, the security grounds (attacker, what they control, boundary, precondition, what was shown), then the cause and the fix in behaviour terms, with the two design reasons a maintainer would ask about (`target=` without `default_target=`, and `qubes.Gpg` left as is). Then the bold Testing and verification fold (three to five sentences, proof link), one plain fold with the decisive lines (the import on `main` and on the branch, and the CI check failing and passing), and the disclosure sentence last.
T2. A near-empty body like the repository's own merged PRs (two empty, one of five words). Too little for a `sec` item, which needs its grounds visible (description skill D4.1).
T3. Keep the current body. It breaks the "decisive lines only" rule and is close to GitHub's 65,536-character limit.

Maintainers' preference: T1. Evidence: marmarek, status room, 15 Dec: "concise description what the change (is supposed to) do and why", and testing info "should not be mixed with the actual description"; the guide says the reason lives in the commit message, so the visible text starts from the fix commit's message.

prose_writer.py writes the body from FACTS.md, the final diff and three example bodies. The repository has only three merged PRs, two of them empty, so the examples are #1 (fepitre) and two short bug-fix bodies that marmarek wrote and merged in the sibling repository QubesOS/qubes-ansible (#43 and #25; `examples/SOURCES.md`).

## Decision

After round 1 (GPT 6.3 Astra, 3 blocking points, all answered in `round-1/RESPONSES.md`; its choice: A and a revised T1):

- Code: option A, written again in this lane with the same lines, as two commits (fix, then test); final tree `0713fb8d`. The new assert stays its own task.
- Proof: the 15 Dec live runs stand for the final tree. A new proof folder `QubesOS__qubes-ansible-collections__5-rev` maps the new commits to the tested trees, holds this lane's per-commit checks and quotes the decisive lines of the live runs; the body links it.
- Text: T1, with the bold Testing and verification fold (where it ran, before and after, normal use, the whole `tests/test.yml` not finishing on either tree in that lab, Fedora 44 only, one screenshot, the proof link) and one plain fold per run (before, after, normal use, CI check) with the decisive lines only. Title unchanged. No reply, since nobody asked for the change. No `Fixes` or `Related to` line: no issue exists for this rule, and qubes-issues#11398 is a different mechanism in split GPG itself.
