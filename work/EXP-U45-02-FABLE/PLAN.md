# PLAN: EXP-U45-02, qubes-ansible-collections split_gpg lets clients import keys with no prompt

Plan round 1 and commit 6eb4e5c: anthropic/claude-fable-5-1. Revision after round 1, the final patch and the texts: anthropic/claude-opus-5-5 (writer gate at 10:26 UTC: Fable 5.2 and 5.1 unavailable).

## Problem

A compromised client qube configured by the `qubesos.setup` split_gpg playbook can add public keys to the vault keyring with no confirmation. The policy template writes `allow` for `qubes.GpgImportKey`, the vault-side service is a bare `gpg2 --no-tty --import`, and Qubes OS ships no rule for this service since R4.2 (dom0 spec: the default policy "was removed in Qubes OS 4.2"), so without the collection the call is denied. Other clients of that vault then get a good signature (unknown validity) for data signed with such a key.

## Owner of the state

`playbooks/templates/split-gpg.policy.j2` owns what dom0 allows between clients and the vault; the "Install split-GPG RPC policy" play only renders it, one file per vault, one pair of lines per client. Sibling: `qubes.Gpg` on the line above is `allow` because the vault asks before serving a client (`qubes.Gpg` service prompt; the repository's own test pre-authorizes it with `/run/qubes-gpg-split/stat.<client>`). Fixture: `tests/verify-split-gpg.yml` reads the rendered policy and asserts strings in it (CI `r4.3:ansible-deploy` through `tests/test.yml`). Existing mechanism: qrexec `ask target=<vm>` offers only that qube.

Places this patch will change: `playbooks/templates/split-gpg.policy.j2` (one word), `tests/verify-split-gpg.yml` (one assertion task). Not touched: `version`, `rel`, `galaxy.yml`, README (it describes `qubes.Gpg` routing only, which stays true).

## Options

A. `allow` -> `ask` on the import line, `target={{ vault }}` kept. The prompt lists only the vault, which the user selects before OK is enabled (`qrexec_policy_agent.py` `_set_initial_target` with no default target). Matches `qubes-gpg-import-key(1)` ("This will cause a prompt in dom0 to confirm the import") and the docs ("A safe, unspoofable user consent dialog box is displayed").
A2. A plus `default_target={{ vault }}`: one click less. The docs document `default_target=` for `qubes.Gpg` and warn: "because this makes it easier to accept Split GPG's qrexec authorization prompts, it may decrease security if the user is not careful in reviewing presented prompts. This may also be inadvisable if there are multiple app qubes with Split GPG set up."
B. Drop the import line: imports from clients are denied, as without the collection. Breaks the documented `qubes-gpg-import-key` flow for playbook users.
C. A playbook variable for the import action. split_ssh has a `policy` knob for its one service, which has no vault-side prompt; here only the import rule lacks a prompt, so a knob adds machinery for one value (C3.2) and would allow the silent import again.

## Maintainers' preference, with evidence

A. Smallest change (C3.1; the "one-line fix" remark is marmarta's, https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362). Keeps ben-grande's `@default` + `target=` routing (https://github.com/QubesOS/qubes-ansible-collections/pull/1#discussion_r3300342333). The prompt is upstream's documented design, and an R4.0 report of the same empty-target prompt was answered "normal, expected behavior" (https://github.com/QubesOS/qubes-issues/issues/4675). No new variable (C3.2). Test in the existing verify fixture (guide, Fixtures row).

## Texts

Commit `split_gpg: ask before a client imports keys into the vault`, body: what was wrong, why `ask target=`, why no `default_target=`, the test. PR title = subject + ` [sec:low]` (provisional, priority judge). PR body: the compromised client and the four grounds first, cause and fix in behaviour terms, one verification sentence with PROOF_URL, one full-screen screenshot of the patched prompt, folds per run (stock, patched, reverted, CI test and lint), `Models used:`, `Written with AI assistance.`

## Proof (private nested Qubes OS 4.3.2 lab, KSM on at L0: stated in the proof README only)

Packages built from `main` 71aa245 and from the branch in a Fedora 41 container with the repository spec, installed in dom0 next to `qubes-ansible` 1.4.3 and `ansible` from the R4.3 and Fedora repositories. Qubes by role: `vault-gpg` (new, no network), `work` and `personal` (installer defaults), as in the README example `-e vault=vault-gpg -e clients=work,personal`.

Each arm: install the package, run the playbook, show the policy file, delete the signer key in the vault and check it is absent, verify from `work` (status lines and `git verify-commit` with `qubes-gpg-client-wrapper`), import from `personal` with `qubes-gpg-import-key` in a login shell, record dom0's qrexec log line and the matching rule, verify again.
- stock: silent import, `work` goes from NO_PUBKEY to GOODSIG and `git verify-commit` from 1 to 0.
- patched: prompt (screenshot); cancel leaves the key absent and `work` at NO_PUBKEY; accept through `qubes-gpg-client-wrapper --import` imports; normal list, sign and verify from `work` still work.
- reverted: silent again.
CI: `tests/test.yml` then `tests/cleanup.yml` on main plus the new test (fails at the new assertion), on the branch (passes), on the branch with the template hunk reverted (fails). Lint on both trees. `qubes-policy-lint` on the rendered file. Rule-form table (allow, ask target=, ask target= default_target=, named destination) from qrexec's parser, proof README only.

## Decision

Option A, chosen after round 1 (RESPONSES.md there): Astra and Gemini chose A; Opus chose A2, rejected because the docs warn against preselecting these prompts and the upstream prompt for this service never preselected (#4675).
