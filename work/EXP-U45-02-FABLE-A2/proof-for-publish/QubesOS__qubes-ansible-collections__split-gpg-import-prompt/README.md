# Split GPG playbook lets clients add keys to the vault without a prompt in dom0

Clients that the split GPG playbook configures can add a public key to the vault's keyring, and dom0 doesn't ask. The playbook is part of the Qubes OS Ansible collection, `qubesos.setup`. So an attacker who controls one client can put their own key into the vault, a separate qube that the other clients use to check signatures. In the runs below on Qubes OS 4.3.2, `git verify-commit` in another client then accepted a commit signed with that key.

gpg still warns that no trusted signature certified the key. The effect on another client needs a vault that two or more clients share. The playbook is optional, and `qubes-ansible-setup` isn't in the Qubes OS 4.3 repositories (`repo-check/repo-check.txt`, checked on 15 Dec 2026).

The fix makes dom0 ask before each import instead of allowing it: the rule becomes `ask target=<vault>`. The playbook writes this rule on every run, so a setup gets the fix the first time the playbook runs after the fixed collection is installed. The runs in this folder show the problem with the package built from `main`, the prompt with the package built from the fix, and the problem again after going back to the first package. I also ran the CI test of the repository and its lint.

## Result

| Policy in dom0 | Import from `personal` | dom0 log | Check of the signed data in `work` |
|---|---|---|---|
| no rule (Qubes OS default) | refused | `denied: no matching rule found` | not run |
| package from `main` | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` before, `GOODSIG` after |
| package from the fix, prompt canceled with Escape | refused at the prompt | `denied: denied by the user` | `NO_PUBKEY` before and after |
| package from the fix, vault picked and OK clicked | imported | `allowed to vault-gpg` | `GOODSIG` after |
| package from `main` again | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` before, `GOODSIG` after |

`git verify-commit` in `work` tells the same story: exit code 1 before a silent import, 0 after it. With the fix, `work` still lists keys, signs and verifies, and `qubes.Gpg` still runs without a dom0 prompt.

## Environment

- Qubes OS 4.3.2 (R4.3) in a KVM virtual machine, with KSM on in the KVM host. Nothing here measures timing or memory. The run logs record the boot ID of dom0, `4ee5ac55-a863-4863-b69b-b0967a840ccb`.
- dom0: xen 4.19.6-7, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15, qubes-gpg-split-dom0 2.0.87, qubes-ansible 1.4.3, ansible 9.13.0 and ansible-core 2.16.14. The last three were installed with `qubes-dom0-update` (`logs/prep-dom0-packages.log`). qubes-ansible came from `qubes-dom0-current`, and ansible and ansible-core from the Fedora 41 `updates` repository.
- Template `fedora-44-xfce`: qubes-gpg-split 2.0.87, gnupg2 2.4.9, git-core 2.56.1, qubes-ansible-vm 1.4.3.
- The vault, `vault-gpg`, is a new app qube with no network. The two clients are the default qubes from the installer, `work` and `personal`. `personal` plays the compromised client, with a key of its own ("Release Signer") and data signed with it. `work` holds a copy of that data and checks the signatures through the vault. The vault has a key of its own as well ("Vault Owner"), for the normal-use checks.
- The playbook ran as the README of the collection shows: `ansible-playbook qubesos.setup.split_gpg -e vault=vault-gpg -e clients=work,personal`.

## Packages

I built both packages in a Fedora 41 container from `git archive` of their commit, with the spec template of the repository and its version and release filled in (`build/qubes-ansible-setup.spec`):

```sh
git archive --format=tar.gz --prefix=qubes-ansible-setup-0.2.0/ 71aa245 > stock-71aa245.tar.gz
git archive --format=tar.gz --prefix=qubes-ansible-setup-0.2.0/ a86acc0 > patched-a86acc0.tar.gz
podman run --rm -v "$PWD":/work:Z registry.fedoraproject.org/fedora:41 bash /work/build-in-container.sh stock-71aa245.tar.gz .fc41
podman run --rm -v "$PWD":/work:Z registry.fedoraproject.org/fedora:41 bash /work/build-in-container.sh patched-a86acc0.tar.gz .ga86acc0.fc41
```

The fix was built from commit `a86acc0` (tree `0713fb8d`), before signing. `build/SHA256SUMS.txt` has the hashes of both packages. Each run installed its package in dom0 with `rpm -Uvh --oldpackage`, or found it already installed, and ran the playbook again, which rewrote `/etc/qubes/policy.d/30-split-gpg-vault-gpg.policy`.

## What each run does

`scripts/` has every script as it ran in dom0. The logs are as the scripts wrote them, minus ANSI color codes and other control bytes. A run (`scripts/run-arm.sh`) goes through these steps:

1. Install the package and run the playbook.
2. Show the import rule in the installed template and the policy file the playbook wrote, and check that file with `qubes-policy-lint`.
3. Print the qrexec policy evaluation. `scripts/evalpol.py` calls the parser that qrexec itself uses.
4. Delete the signer key in the vault and check that it's gone. Pre-approve the vault-side prompt for `work`, as the split GPG test of the repository does.
5. In `work`, check the signed file with `qubes-gpg-client-wrapper --status-fd 1 --verify`. Check the signed commit with `git verify-commit`, with git set up as the split GPG documentation shows.
6. In `personal`, run the documented `qubes-gpg-import-key ~/proof/signer.asc` in a login shell. The login shell takes `QUBES_GPG_DOMAIN=@default` from the profile script of the split GPG package.
7. Print the qrexec log line in dom0, the vault keyring and the checks in `work` again.

With the fix, the import waits at the prompt. I canceled the first import with Escape. The second import went through `qubes-gpg-client-wrapper --import`, which runs `qubes-gpg-import-key`. I accepted it: I opened the Target list, selected `vault-gpg` and clicked OK. The key press and the clicks reached the X session of dom0 through `xdotool` (the `prompt-*.sh` scripts). After the accepted import, `work` listed keys, signed and verified with the key of the vault owner (`scripts/normal-use.sh`).

| Log | Run |
|---|---|
| `logs/setup.log` | versions, qubes, keys and signed data |
| `logs/no-collection.log` | policy file removed: the Qubes OS default |
| `logs/arm-stock.log` | package from `main` |
| `logs/arm-patched.log` | package from the fix: install, playbook, state before the import |
| `logs/prompt-wait-cancel.out`, `logs/prompt-cancel.out`, `logs/arm-patched-cancel.log` | the prompt, Escape, and the state after |
| `logs/prompt-wait-accept.out`, `logs/prompt-accept.out`, `logs/arm-patched-accept.log` | the prompt, the clicks, and the state after |
| `logs/arm-patched-normal-use.log` | list, sign and verify from `work` with the fix |
| `logs/arm-reverted.log` | package from `main` again |
| `logs/playbook-*.log` | the playbook output of each run |

## Screenshots

Full-screen captures of the dom0 display, taken with the QEMU screendump command while the prompt was open.

![The prompt as it opens: source personal, operation qubes.GpgImportKey, no target, OK disabled](01-prompt-import-request.png)

In the import that I canceled, the prompt opens with no target preselected, and OK is disabled.

![The Target list is open and offers only vault-gpg](02-prompt-target-list.png)

In the import that I accepted, the Target list offers only the vault.

![vault-gpg is selected and OK is enabled](03-prompt-target-chosen.png)

Once I pick the vault, OK is enabled.

## CI test and lint

The new check is in `tests/verify-split-gpg.yml`, which `tests/test.yml` runs after it deploys split GPG. On the same system I ran the split GPG steps of `tests/test.yml` with the variables of the CI job, each followed by `tests/cleanup.yml`. The commands are in `scripts/ci-arm.sh`.

| Tree | Import rule | Result |
|---|---|---|
| `main` with only the new check (tree `4bbdb207`, which is also this branch with its template line reverted) | `allow` | fails at "Assert GPG policy asks before key import" (rc 2) |
| this branch (tree `0713fb8d`) | `ask` | passes (rc 0) |

The first run wrote `logs/ci-base*.log`. The second wrote `logs/gpg-ci-patched*.log`.

The whole `tests/test.yml`, as the CI job runs it, didn't pass on this machine, on `main` or with this branch. Every run failed in the split SSH part, which this change doesn't touch, because qubes didn't start within the qrexec timeout. In the run on `main` and in branch runs 2 and 3, dom0 logged "Cannot connect to qrexec agent for 120 seconds" for client qubes. In branch run 1, the same happened after 600 s for a management disposable (`logs/full-runs-journal.log`).

| Run | Tree | Result |
|---|---|---|
| `main` | `3fa59bcf` (commit `71aa245`, unmodified) | rc 2: `ci-work` didn't start in time during the split SSH client step, and a later split SSH check that compares both clients failed without its results |
| this branch, run 1 | `0713fb8d` | rc 2: the run stopped before any split GPG step, because the management disposable for `ci-personal` didn't start in 600 s, and the dom0 package update for split SSH timed out through `sys-firewall` |
| this branch, run 2 | `0713fb8d` | rc 2: `ci-personal` didn't start in time during the split SSH client step. No other host failed, and both split GPG policy checks passed, the new one included |
| this branch, run 3 | `0713fb8d` | rc 2: neither client started in time during the split SSH client step, and later starts failed in libxenlight |

The run on `main` and branch run 3 followed each other, both with `sys-net` as the update qube. Before each of them, the script removed the test policy files of earlier runs (`scripts/ci-all3.sh`). Run 2 used `sys-net` too (`scripts/ci-all2.sh`). The logs are `logs/full-main*.log` and `logs/full-branch-run*.log`.

Lint ran with the CI commands. `yamllint .` passes on both trees. `ansible-lint` 26.11.1 passes on both trees with the same 6 `jinja[spacing]` warnings, all in files this change doesn't touch. The shellcheck selection of the CI job matches no file (`lint/`).

## Scope and earlier attempts

- I tested only Fedora 44 qubes. A dom0 rule is the same for every template.
- No run called the vault by name (`QUBES_GPG_DOMAIN=vault-gpg`) instead of `@default`. The collection has no rule for such calls before or after the change, and the qrexec policy evaluation in each run denies them (`AccessDenied` for `personal -> vault-gpg`).

`logs/earlier-attempts/` keeps the tries that stopped before the import could show anything: the first dom0 package install, which timed out, and three runs with the package from `main` whose playbook failed. One of them started from a directory the user can't read. In the other two, management disposables missed the qrexec connect timeout (120 s and 600 s) while the test machine was short of memory. None of them wrote the policy file, and qrexec denied the two that went on to the import, with `no matching rule found`.

Models used: finding by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification by Claude Opus 5.5, Claude Fable 5.2 and GPT 6.3 Astra, patch by Claude Fable 5.1 and Claude Opus 5.5, tests by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
