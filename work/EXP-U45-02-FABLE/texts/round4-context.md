# Context for the prose round (EXP-U45-02-FABLE, round 4)

What is judged: the PR title and the PR body for QubesOS/qubes-ansible-collections, exactly as they would be posted. The commit (`a86acc0`, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, base `main` `71aa2456e23875fcb8353af684811cb7d800d214`) passed the patch round (round 2) and the shape round (round 3, clean); its commit message is in `commit-msg.txt` for reference only. The PR has one commit; the repository's merged PRs have bodies of 0 to 5 words, and maintainers read the commit message.

Placeholders the publisher fills in before posting: `PROOF_URL` becomes the permalink of the proof README in the public tracker; `PROOF_BASE` becomes the permalink of the proof folder, so `PROOF_BASE/02-prompt-target-list.png?raw=true` renders the screenshot inline. The proof README is given as context (`README.md`), with every log it names in the same folder.

Kind and tag: `[sec:low]`, provisional for the skeptical priority judge. Decided in round 1 (RESPONSES.md there): no `Fixes` line (there is no issue), qubes-issues#11398 (a separate split-gpg trust problem of ours) is not referenced, the prompt keeps `target=` and has no `default_target=`.

Facts and where they are shown:
- The rule on `main`: `playbooks/templates/split-gpg.policy.j2` line 3, `qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}`.
- The vault side runs `/usr/bin/gpg2 --no-tty --import` with no confirmation: `qubes.GpgImportKey.service` in QubesOS/qubes-app-linux-split-gpg (7cf7339, 2.0.89; 2.0.87 installed in the test).
- Qubes OS ships no rule for the service: in dom0 `grep -rl GpgImportKey /etc/qubes/policy.d/ /etc/qubes-rpc/policy/` returns 1, qrexec's own parser gives `AccessDenied (no matching rule found)`, and the documented import command is denied with `denied: no matching rule found` (`logs/setup.log`, `logs/no-collection.log`).
- Man page: `doc/qubes-gpg-import-key.rst` line 16 in qubes-app-linux-split-gpg 7cf7339: "This will cause a prompt in dom0 to confirm the import before proceeding."
- Split GPG documentation (https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html), on `default_target=`: "Note that, because this makes it easier to accept Split GPG's qrexec authorization prompts, it may decrease security if the user is not careful in reviewing presented prompts. This may also be inadvisable if there are multiple app qubes with Split GPG set up." On imports: "A safe, unspoofable user consent dialog box is displayed."
- The vault asks before it serves `qubes.Gpg`: `qubes.Gpg.service` shows a zenity question unless the client was approved in the last `QUBES_GPG_AUTOACCEPT` seconds (300 by default); the repository's `tests/verify-split-gpg.yml` pre-approves the client with `/run/qubes-gpg-split/stat.<client>`.
- `qubes-ansible-setup` is in none of the R4.3 repositories (current, current-testing, security-testing; host fc41 and vm fc42 to fc44), checked at 13:24 UTC on 15 Dec 2026 from the repositories' metadata (`repo-check/repo-check.txt`). `qubes-ansible` and its subpackages are there.
- Live runs, Qubes OS 4.3.2 with qubes-core-qrexec-dom0 4.3.15, packages built from `main` and from the branch with the repository's spec in a Fedora 41 container, playbook run as the collection's README shows with vault `vault-gpg` and clients `work` and `personal`:

  | Policy in dom0 | Import from `personal` | dom0 log | `work` |
  |---|---|---|---|
  | no rule | refused | `denied: no matching rule found` | not run |
  | package from `main` | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` then `GOODSIG` (TRUST_UNDEFINED, "not certified" warning); `git verify-commit` 1 then 0 |
  | branch, Cancel | refused | `denied: denied by the user` | `NO_PUBKEY` before and after |
  | branch, OK | imported | `allowed to vault-gpg` | `GOODSIG` |
  | `main` again | imported, no prompt | `allowed to vault-gpg` | `NO_PUBKEY` then `GOODSIG`, `git verify-commit` 1 then 0 |

  With the branch, qrexec's own evaluation gives `AskResolution targets_for_ask=['vault-gpg'] default_target=None`; listing, signing and verifying from `work` with the vault's own key still work, and dom0 logs `qubes.Gpg+: work -> @default: allowed to vault-gpg` with no prompt.
- CI test, as the repository's CI job runs it (`sudo ansible-playbook -vvvv tests/test.yml -e test_template=fedora-44-xfce -e test_prefix=ci`, then `tests/cleanup.yml`), on the same Qubes OS 4.3.2 system: the split GPG steps of `tests/test.yml` (`tests/setup.yml`, `tests/cleanup-mgmt-dispvms.yml`, `playbooks/split_gpg.yml`, `tests/verify-split-gpg.yml` with `-e vault=ci-vault-gpg -e clients=ci-work`, which `tests/test.yml` passes), then `tests/cleanup.yml`. On `main` plus the new check only (tree `4bbdb207`, identical to the branch with its template line reverted) the run fails at "Assert GPG policy asks before key import" (rc 2; the existing "allows client to vault" assertion passes). On the branch it passes (rc 0): both assertions pass, and the vault boot and verify steps after them pass. The whole `tests/test.yml` on the branch: the first try stopped in the split SSH part, before any split GPG step (the management disposable for `ci-personal` missed qrexec's 600 s connect timeout on the loaded test machine, and the dom0 package update for split SSH timed out on the Fedora mirrors through `sys-firewall`); a second try with `sys-net` as update qube is running. The PR body therefore claims only the split GPG check.
- Lint, CI's commands: `yamllint .` rc 0 on both trees; `ansible-lint` 26.11.1 passes with the same 6 `jinja[spacing]` warnings on both trees, in files the patch doesn't touch; the shellcheck selection matches no file (`lint/`).

Untested: Debian or Whonix qubes (the change is a dom0 rule); a client that names the vault instead of `@default` (no rule of the collection matches it before or after).
