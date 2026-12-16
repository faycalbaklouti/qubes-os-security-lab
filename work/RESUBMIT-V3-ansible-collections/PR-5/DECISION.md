# PR-5 decision: QubesOS/qubes-ansible-collections#5

Decision: **rewrite**, with the same behaviour and the same final tree. Every changed line is written again in this lane by Claude Opus 5.5, and the one commit becomes two: the fix first, then the test that needs it. The body is written again under the 15 Dec standards. The title, kind and base stay as they are.

## State read (16 Dec, 03:4x UTC)

- PR: open, not a draft, mergeable, head `9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2` (tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, signed), base `main` = `71aa2456e23875fcb8353af684811cb7d800d214`. Branch `fix/split-gpg-import-ask` on `faycalbaklouti/qubes-ansible-collections`. Sources: GitHub snapshot taken 03:03:15Z and `git ls-remote` (refs/pull/5/head = 9bd6c82, refs/heads/main = 71aa245).
- Reviews 0, comments 0, labels none, no linked issue. Nobody asked for a change, so no reply goes with the revision.
- Body: 64,365 characters, 8 folds with full logs, `Models used:` line and `Written with AI assistance.` (the pre-15 Dec form).
- One commit holds both files: `playbooks/templates/split-gpg.policy.j2` 1+/1- and `tests/verify-split-gpg.yml` 7+. `git diff --shortstat origin/main pr5`: `2 files changed, 8 insertions(+), 1 deletion(-)`.
- Duplicates: the repository has PRs #1 to #5 and no issues; open PR #4 (fepitre, audiovm/guivm, 25 files) touches neither file; `docs/submissions.md` lists only #5 for this repository; the judge queue has only the superseded EXP-U45 items (held or done). Not a duplicate.

## Why rewrite, not keep

1. The shipped code has no readable author transcript. Commit `a86acc0` (signed as `9bd6c82`) came from lane EXP-U45-02-FABLE. That lane ran on lanes4: its STATUS says "lanes4 went away before the lane wrote STATUS", and aws2 has no `/srv/lanes/EXP-U45-02-FABLE/`. Its own record names Claude Fable 5.1 and Claude Opus 5.5, but under the brief such code counts as unverified and is written again here. The follow-up lane EXP-U45-02-FABLE-A2 (aws2 transcript, 199 of 199 assistant messages `claude-opus-5-5`) changed only the texts.
2. The commit layout breaks the 15 Dec rule: the test sits in the fix commit.

## Why the same lines

The change is the one I would write, so the rewrite keeps it byte for byte:

- Owner: `playbooks/templates/split-gpg.policy.j2`, the only place in the repository that grants `qubes.GpgImportKey` (`git grep -n GpgImportKey origin/main`: 1 hit, line 3). The playbook writes it into `/etc/qubes/policy.d/30-split-gpg-<vault>.policy` on every run, so no other file needs to change.
- `qubes.GpgImportKey` rule: 1 place on base, 1 on head. No new helper, variable, task or file.
- `ask target=<vault>` keeps the routing the line already has. No `default_target=`: the split GPG documentation warns that a preselected target makes these prompts easier to accept by mistake.
- `qubes.Gpg` keeps `allow`: the vault-side split GPG service asks before it serves a client, and the repository's own test pre-approves that prompt (`tests/verify-split-gpg.yml`, "Pre-authorize split-GPG access for client").
- Test: one `ansible.builtin.assert` task in the existing dom0 policy play of `tests/verify-split-gpg.yml`, reusing its `_gpg_policy` slurp. It checks the exact line the template writes for the test client.
- No test calls `qubes.GpgImportKey` (the end-to-end part lists keys through `qubes.Gpg` only), so `ask` can't block the CI deploy test.

Because the lines stay the same, the final tree stays `0713fb8d`. The published proof (tracker commit `85ba428b`, `proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/`) ran on packages built from that tree and from `main`, and its CI-check arms ran on trees `4bbdb207` (main plus the test, which is also the branch with its template line reverted) and `0713fb8d`. Both still hold, so no new live run. The new fix-only commit ships the same files as the final tree (`tests/` isn't packaged), and this lane checks it with lint, a package-content comparison and the policy checks at the template level.

## Considered and left out

- Removing the import rule. Qubes OS 4.2 and later ship no rule for `qubes.GpgImportKey`, so imports would be denied. But `qubes-gpg-import-key(1)` documents the import with a dom0 prompt, and split GPG's own policy file (`$anyvm $anyvm ask`, packaged until Qubes OS 4.1) did the same. Removing the rule would take away a documented feature.
- A variable to choose the action, as `split_ssh` has with `policy`. That is new machinery nobody asked for (C3.2).
- A README change. The README describes only the `qubes.Gpg` rule and never mentioned the import rule, so it stays accurate.
- Asking for `qubes.Gpg` too. It isn't the bug, and the vault already asks.

## Upstream evidence for `ask`

| Source | What it says |
|---|---|
| `qubes-gpg-import-key(1)`, qubes-app-linux-split-gpg `7cf7339` `doc/qubes-gpg-import-key.rst` | "This will cause a prompt in dom0 to confirm the import before proceeding." |
| qubes-app-linux-split-gpg `qubes.GpgImportKey.policy` | `$anyvm  $anyvm  ask`, installed only `%if 0%{?fedora} <= 32` (spec: "It used to include default policy, but it was removed in Qubes OS 4.2, due to new graphical tool handling that now.") |
| qubes-desktop-linux-manager `qubes_config/global_config/global_config.py:424-430` | the Global Config split GPG page manages only `service_name="qubes.Gpg"` (`50-config-splitgpg`), nothing for imports |
| proof `logs/setup.log` (Qubes OS 4.3.2, qubes-gpg-split-dom0 2.0.87) | no shipped policy file mentions `qubes.GpgImportKey`; `qubes.GpgImportKey personal -> @default: AccessDenied (no matching rule found)` |
