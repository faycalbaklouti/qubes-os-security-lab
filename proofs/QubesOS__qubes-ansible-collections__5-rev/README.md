# QubesOS/qubes-ansible-collections#5: revision of 16 Dec 2026

Security grounds: an attacker who controls one client qube that the split GPG playbook configured can add their own key to the keyring of the vault, a separate qube, and dom0 doesn't ask. The other clients of that vault check signatures against that keyring. On Qubes OS 4.3.2, `git verify-commit` in another client then accepted a commit signed with that key, while gpg warned that no trusted signature certified the key. This needs the optional playbook, and the effect on another client needs a vault that two or more clients share.

The revision splits the one commit of the PR into two: the fix, then the test that needs it. The files don't change, so the package and the tests don't change either, and the end-to-end record of 15 Dec applies to this branch.

| | |
|---|---|
| Base | `main` at `71aa2456e23875fcb8353af684811cb7d800d214` (tree `3fa59bcf`) |
| Posted head (one commit) | `9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2`, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` |
| Tested on 15 Dec | `a86acc0099e360be27ad15a7ef724949a0bf6d40`, the posted commit before signing, tree `0713fb8d` |
| Revision, commit 1 (fix), before signing | `ef07f8a2f2c9998c508406d6493ebf02e4a13d82`, tree `76ed08b2161208c6e0294978aa641dadf869e198` |
| Revision, commit 2 (test), before signing | `79c25d9e1f53704428e658499d5f85278e2fc46d`, tree `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` |
| `main` plus only the new check | tree `4bbdb207176ee4019da0c90b7ce5c40f8e8d5494`, which is also the final tree with the template line reverted |

Signing changes the commit IDs but not the trees. To check this, fetch both heads into a clone of the repository:

```sh
git diff 9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2 <new head>   # prints nothing
git rev-parse '<new head>^{tree}'   # prints 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187
```

The fix commit changes one word in the policy template, `playbooks/templates/split-gpg.policy.j2`:

```diff
-qubes.GpgImportKey * {{ client }} @default allow target={{ vault }}
+qubes.GpgImportKey * {{ client }} @default ask target={{ vault }}
```

The test commit adds one check to the dom0 policy play of `tests/verify-split-gpg.yml`. The check reads the policy file that the playbook wrote and asserts that the file has the exact `ask` rule for the test client.

Three facts behind the rule, with their sources:

- The vault side of the call imports with no confirmation of its own: the service runs `/usr/bin/gpg2 --no-tty --import` ([qubes.GpgImportKey.service](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/qubes.GpgImportKey.service#L2)). So with `allow`, nobody is asked.
- For `qubes.Gpg`, the vault asks the user before it serves a client, unless that client was approved within the last few minutes ([qubes.Gpg.service](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/qubes.Gpg.service#L29-L36)). That is why its `allow` rule stays. The test of the repository approves that prompt ahead of time for its client ([tests/verify-split-gpg.yml](https://github.com/QubesOS/qubes-ansible-collections/blob/71aa2456e23875fcb8353af684811cb7d800d214/tests/verify-split-gpg.yml#L84-L89)), and so did the runs below.
- The playbook writes the policy file from the template on every run ([playbooks/split_gpg.yml](https://github.com/QubesOS/qubes-ansible-collections/blob/71aa2456e23875fcb8353af684811cb7d800d214/playbooks/split_gpg.yml#L173-L191)). So an existing setup gets the `ask` rule the next time the playbook runs after the updated collection is installed.

## End-to-end record (15 Dec)

The 15 Dec runs used Qubes OS 4.3.2 in a KVM virtual machine, with packages built from `main` and from tree `0713fb8d`. The full record is in [proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/README.md): every command, log and script, and the three screenshots. The playbook ran as the README of the collection shows, with one vault and two clients. One client, `personal`, played the compromised one. The other, `work`, checked data signed with the key of the first.

| Policy in dom0 | Import from `personal` | dom0 log | Check in `work` |
|---|---|---|---|
| no rule, as Qubes OS ships | refused | `denied: no matching rule found` | not run |
| package from `main` | imported, no prompt | `allowed to vault-gpg` | `git verify-commit`: exit code 1 before, 0 after |
| package from this branch, prompt canceled | refused | `denied: denied by the user` | key not in the vault |
| package from this branch, vault selected and OK clicked | imported | `allowed to vault-gpg` | key in the vault |
| package from `main` again | imported, no prompt | `allowed to vault-gpg` | `git verify-commit`: exit code 1 before, 0 after |

Qubes OS 4.2 and later ship no rule for this call. The split GPG dom0 package says that its default policy "was removed in Qubes OS 4.2" ([rpm_spec/gpg-split-dom0.spec.in](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/rpm_spec/gpg-split-dom0.spec.in#L43-L44)). On the Qubes OS 4.3.2 test machine, no policy file mentioned the call ([logs/setup.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/setup.log)).

With this branch, `work` still listed keys, signed and verified, and `qubes.Gpg` ran with no dom0 prompt. Whenever the key got into the vault, gpg in `work` reported a good signature and warned that no trusted signature certified the key.

Below are the decisive lines of each run. Lines that start with `#` are labels. I copied every other line from the linked log.

Before: package built from `main` ([logs/arm-stock.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-stock.log))

```
# work, the other client, before the import:
$ git -C demo verify-commit HEAD
verify-commit rc=1
# personal, the client playing the compromised one:
$ qubes-gpg-import-key ~/proof/signer.asc
gpg: key E9C51600C6E37EF1: public key "Release Signer <release@example.org>" imported
import rc=0
# dom0 log:
2026-12-15T12:05:53+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
# work, after the import:
$ git -C demo verify-commit HEAD
gpg: Good signature from "Release Signer <release@example.org>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
verify-commit rc=0
```

After: package built from this branch, prompt canceled, then accepted ([logs/arm-patched-cancel.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-patched-cancel.log), [logs/arm-patched-accept.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-patched-accept.log))

```
# canceled with Escape:
$ qubes-gpg-import-key ~/proof/signer.asc
Request refused
import rc=126
2026-12-15T13:28:15+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey: personal -> @default: denied: denied by the user /etc/qubes/policy.d/30-split-gpg-vault-gpg.policy:4
signer key in vault: rc=2 (0 = present, 2 = absent)
# vault selected, OK clicked:
$ qubes-gpg-client-wrapper --import ~/proof/signer.asc
wrapper import rc=0
2026-12-15T13:31:49+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.GpgImportKey+: personal -> @default: allowed to vault-gpg
signer key in vault: rc=0 (0 = present, 2 = absent)
```

![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)

Only `vault-gpg` is listed, and dom0 preselects no target.

Normal use from `work` with this branch ([logs/arm-patched-normal-use.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/arm-patched-normal-use.log))

```
$ qubes-gpg-client-wrapper --list-keys owner@example.org
list rc=0
$ qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt
sign rc=0
$ qubes-gpg-client-wrapper --verify note.txt.asc note.txt
verify rc=0
2026-12-15T13:31:52+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
```

CI check: the split GPG steps of the CI test, run with the variables of the CI job. The logs of `main` plus only the new check are [ci-base.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/ci-base.log) and [ci-base-test.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/ci-base-test.log). The logs of this branch are [gpg-ci-patched.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/gpg-ci-patched.log) and [gpg-ci-patched-test.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/logs/gpg-ci-patched-test.log).

```
# main plus only the new check:
TASK [Assert GPG policy asks before key import] ********************************
fatal: [localhost]: FAILED! => {
    "assertion": "('qubes.GpgImportKey * ' + prefix + '-work @default ask target=' + prefix + '-vault-gpg') in (_gpg_policy.content | b64decode).splitlines()",
    "changed": false,
    "evaluated_to": false,
    "msg": "Assertion failed"
}
test rc=2
# this branch:
TASK [Assert GPG policy asks before key import] ********************************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}
test rc=0
```

The whole `tests/test.yml`, as the CI job runs it, didn't finish on that test machine, on `main` or with this branch. Every run failed in the split SSH steps, which this change doesn't touch, because qubes didn't start within the qrexec timeout of 120 s (one run: 600 s for a management disposable). In the branch run that got furthest, both split GPG policy checks passed. I tested only Fedora 44 qubes. A dom0 rule doesn't depend on the template.

## Each commit on its own (16 Dec)

These checks ran on a Linux machine, in a Python virtual environment with yamllint 1.38.0, ansible-lint 26.11.1 (ansible-core 2.21.7) and ShellCheck 0.9.0. The CI lint job installs the latest yamllint and ansible-lint from pip.

| Commit | Tree | `yamllint .` | `ansible-lint` | shellcheck selection of the CI job | `make install` | dom0 policy check |
|---|---|---|---|---|---|---|
| `main` | `3fa59bcf` | rc 0 | 0 failures, 6 warnings | matches no file | 35 files | the existing checks pass |
| `main` plus only the new check | `4bbdb207` | rc 0 | 0 failures, 6 warnings | matches no file | the same files as `main` | fails at "Assert GPG policy asks before key import", rc 2 |
| commit 1 (fix) | `76ed08b2` | rc 0 | 0 failures, 6 warnings | matches no file | differs from `main` only in the template line | the existing checks pass |
| commit 2 (test) | `0713fb8d` | rc 0 | 0 failures, 6 warnings | matches no file | the same files as commit 1 | all checks pass |

The 6 warnings of ansible-lint are the same on every tree, all `jinja[spacing]` in files this change doesn't touch. The package leaves out the tests, so commit 1 installs exactly what the final commit installs.

The dom0 policy check runs two plays, copied unchanged from the commit under test. The first is "Install split-GPG RPC policy" from the playbook. It writes the policy file from the template. The second is "Verify split-GPG dom0 policy" from the test. It reads that file and checks it. Both get the variables of `tests/test.yml`. So the vault is `ci-vault-gpg`, and the client is `ci-work`. They run as root in a private mount namespace in which `/etc` is an overlay, so the machine's own `/etc` doesn't change. The other plays of the test need real qubes, and the 15 Dec runs above cover them.

```
# main plus only the new check (checks/policy-main-plus-test.txt):
TASK [Assert GPG policy asks before key import] ********************************
[ERROR]: Task failed: Action failed: Assertion failed
-- /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy as written:
qubes.Gpg * ci-work @default allow target=ci-vault-gpg
qubes.GpgImportKey * ci-work @default allow target=ci-vault-gpg
ARM main-plus-test rc=2
# commit 2 (checks/policy-final.txt):
TASK [Assert GPG policy asks before key import] ********************************
ok: [localhost] => {
    "changed": false,
    "msg": "All assertions passed"
}
-- /etc/qubes/policy.d/30-split-gpg-ci-vault-gpg.policy as written:
qubes.Gpg * ci-work @default allow target=ci-vault-gpg
qubes.GpgImportKey * ci-work @default ask target=ci-vault-gpg
ARM final rc=0
```

## Files

| File | What it is |
|---|---|
| `patches/0001-*.patch`, `patches/0002-*.patch` | the two commits before signing |
| `checks/lint-<commit>.txt` | the CI lint commands and their complete output, per commit |
| `checks/lint-summary.txt` | the result lines of the four lint runs |
| `checks/install-compare.txt` | `diff -r` of the `make install` output between the commits |
| `checks/policy-<commit>.txt` | the dom0 policy check, per commit |
| `checks/policy-summary.txt` | the exit code of each policy check |
| `scripts/` | the scripts that produced the files in `checks/` |

The files in these two folders show the virtual environment as `<venv>` and the scratch folders of the checks as `<work>`.

Written with AI assistance: AI models did every step on this page, and nothing was checked by hand.

<!-- models: QubesOS/qubes-ansible-collections#5 -->
## Models used for each step of QubesOS/qubes-ansible-collections#5

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 (lane EXP-U45, transcript aws2 /srv/lanes/EXP-U45/out.jsonl: 116, 53 and 54 assistant messages without errors). RESUBMIT-ATTRIB/attribution.json was generated on 14 Dec, before this PR existed, and has no entry for it. |
| verification | Claude Opus 5.5 confirmed the finding and its kind in lane EXP-U45-ver (aws2 /srv/lanes/EXP-U45-ver/out.jsonl and attempt-1 to attempt-7: 127 Claude Opus 5.5 messages without errors); its Claude Fable 5.2 and GPT 6.3 Astra turns ended in errors or refusals and reached no verdict (that lane's SUMMARY.md). The live runs of 15 Dec on Qubes OS 4.3.2 (stock, patched with cancel and accept, normal use, reverted, no rule, CI check, lint, screenshots): Claude Opus 5.5 in lane EXP-U45-02-FABLE, per that lane's transcript-based record (its transcripts were on lanes4 and can't be read). The per-commit checks of 16 Dec (lint, install comparison, dom0 policy check): Claude Opus 5.5 in this lane. |
| code | Claude Opus 5.5 in this lane (aws2 /srv/lanes/RESUBMIT-V3-ansible-collections/out.jsonl, session 01a27ced; route anthropic, then from about 04:05Z ai-gateway-anthropic, same model): the template line, the test task and both commit messages, written on 16 Dec with its own edits from main. The same lines were first written by lane EXP-U45-02-FABLE (Claude Fable 5.1 first commit, Claude Opus 5.5 revision, per that lane's record; lanes4, no readable transcript); that commit is replaced. |
| review | Earlier code and text, lane EXP-U45-02-FABLE council (15 Dec): rounds 1-2 GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; round 3 shape GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (ship); rounds 4-7 prose GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Earlier text, lane EXP-U45-02-FABLE-A2 council (15 Dec): rounds 1-4 GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Judge before the first post (15 Dec): Claude Opus 5.5 (ai-gateway-anthropic), verdicts/EXP-U45-02-FABLE-A2.json, This lane, COUNCIL/RESUBMIT-V3-ansible-collections-PR-5: GPT 6.3 Astra for round 1 (plan, 3 blocking points, answered), round 2 (patch, clean) and round 3 (shape, ship, tree 0713fb8d); two earlier round-3 attempts produced no critique (round-3-incomplete-1), This lane, COUNCIL/RESUBMIT-V3-ansible-collections-PR-5-body: GPT 6.3 Astra (cut-only round 1: 12 cuts applied, the reader restated the lead, RESULT clean) |
| text | PR body: Claude Opus 5.5 through prose_writer.py in a clean context (MODEL.txt claude-opus-5-5; second run, after the fact sheet named the required items), cut-only round by GPT 6.3 Astra; two facts restored after the cuts (the subject of gpg's warning, and the scope of the tests/test.yml caveat) and the closing disclosure sentence, by Claude Opus 5.5 in this lane. Proof page of the revision (QubesOS__qubes-ansible-collections__5-rev/README.md): Claude Opus 5.5 in this lane. Proof page of the 15 Dec runs: Claude Opus 5.5 in lane EXP-U45-02-FABLE-A2. |
| kind judgement | sec:low: proposed by Claude Opus 5.5 in lane EXP-U45-ver; agreed by the judge, Claude Opus 5.5 (ai-gateway-anthropic), in verdicts/EXP-U45-02-FABLE-A2.json ("sec:low, agrees"); kept by Claude Opus 5.5 in this lane, since the shown effect and its precondition didn't change |
<!-- /models: QubesOS/qubes-ansible-collections#5 -->
