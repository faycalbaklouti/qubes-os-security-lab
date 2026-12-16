# FACTS: QubesOS/qubes-ansible-collections#5

Title (unchanged): `split_gpg: ask before a client imports keys into the vault [sec:low]`
Base: `main`. Two commits: (1) `split_gpg: ask before a client imports keys into the vault`, the policy template line; (2) `split_gpg: test that the policy asks before key import`, one check in `tests/verify-split-gpg.yml`.
Reader: the maintainers of this collection (marmarek merges it; fepitre wrote the split GPG playbook). Nobody has commented on the PR yet.

## Required in the text, in this order

1. First sentence: what goes wrong for the user, with no file, function or variable name in it.
2. The security grounds, in the first two paragraphs, plainly: the attacker controls one client qube that the playbook configured; across the boundary of the vault, a separate qube, they add their own key; the precondition (the optional playbook, and a vault that two or more clients share for the effect on another client); and what I showed on Qubes OS 4.3.2. A paragraph may start with "Security grounds:".
3. The cause and the change, in behaviour terms. State the change itself (the policy asks, dom0 asks); the text and the change are not the subject of a sentence (no "This change ...", no "This PR ...").
4. The bold Testing and verification fold, five sentences at most: where it ran; before; after (cancel, accept, normal use, the CI check); what wasn't tested (the whole `tests/test.yml` didn't finish there on `main` or on this branch, and only Fedora 44 qubes); the proof link. Then the screenshot with its one line.
5. One plain fold per run with the decisive lines below, copied exactly.

## Security grounds (first, in the visible text)

- Attacker: whoever controls one client qube that the collection's split GPG playbook configured. Split GPG exists to keep the keys away from such a client.
- What they control: the qrexec calls that qube makes, here `qubes.GpgImportKey` with a public key of their choice.
- Boundary: the vault is a separate qube. The other clients of that vault check signatures against its keyring.
- Precondition: the user ran the optional split GPG playbook. The effect on another client needs a vault that two or more clients share.
- What was shown, on Qubes OS 4.3.2: with the package built from `main`, a client added its own key to the vault with no prompt in dom0. In another client, `git verify-commit` then accepted a commit signed with that key (exit code 1 before the import, 0 after), while gpg warned that no trusted signature certified the key.

## What goes wrong, for whom

Every client that the split GPG playbook configures can add public keys to the vault's keyring, and dom0 doesn't ask. This affects users of the `qubesos.setup` split GPG playbook.

## Cause

- The playbook's policy template allows the call from each client: `qubes.GpgImportKey * <client> @default allow target=<vault>`.
- The vault side of the call imports the key with no confirmation of its own (the service runs `gpg2 --no-tty --import`).
- Since Qubes OS 4.2, split GPG ships no rule for this call, so dom0 refuses it by default. Source, if the text says this: the split GPG dom0 package description, "It used to include default policy, but it was removed in Qubes OS 4.2" (https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/rpm_spec/gpg-split-dom0.spec.in#L43-L44). Observed on Qubes OS 4.3.2: no policy file mentioned the call, and with the playbook's file removed, dom0 logged `denied: no matching rule found`.

## The change

- The rule becomes `qubes.GpgImportKey * <client> @default ask target=<vault>`. dom0 now asks before each import. The prompt offers only the vault and preselects nothing. Canceling keeps the key out; selecting the vault and clicking OK imports it.
- The playbook writes the policy file on every run, so an existing setup gets the new rule the next time the playbook runs after the updated collection is installed.
- The second commit adds one check to `tests/verify-split-gpg.yml`: the policy file the playbook wrote must contain the exact `ask` rule for the test client.

## Why this design (only what a maintainer would ask)

- `ask`, instead of removing the rule: [qubes-gpg-import-key(1)](https://github.com/QubesOS/qubes-app-linux-split-gpg/blob/7cf73390709f547cfa5065d74b3c7849183d10ae/doc/qubes-gpg-import-key.rst) documents the import with a confirmation prompt in dom0 ("This will cause a prompt in dom0 to confirm the import before proceeding.").
- `target=` stays and there is no `default_target=`: the [Split GPG documentation](https://doc.qubes-os.org/en/latest/user/security-in-qubes/split-gpg.html#advanced-configuration) warns that a preselected target makes these prompts easier to accept by mistake.
- `qubes.Gpg` keeps `allow`: the vault asks the user before it serves a client.

## Verification (the bold Testing and verification fold: three to five plain sentences, the screenshot, the proof link)

- Where: Qubes OS 4.3.2 in a KVM virtual machine, on 15 Dec 2026. I built `qubes-ansible-setup` from `main` and from this branch (the same files as its final commit) and installed each package in dom0. I ran the playbook as the README shows, with a vault and two clients. One client played the compromised one; the other checked data signed with that client's key.
- Before, with the package from `main`: the import went through with no prompt, and `git verify-commit` in the other client went from exit code 1 to 0. The same happened after going back to `main`.
- After, with this branch: dom0 asked before each import. Canceling the prompt kept the key out; selecting the vault and clicking OK imported it.
- Normal use with this branch: the other client listed keys, signed and verified, and `qubes.Gpg` ran with no dom0 prompt.
- CI test: in the split GPG steps of `tests/test.yml`, run with the CI job's variables, the new check failed with the old rule and passed on this branch. The whole `tests/test.yml` didn't finish in that test machine, on `main` or on this branch: qubes missed qrexec's 120 s start timeout in the split SSH steps, which this change doesn't touch.
- Each commit on its own (16 Dec): CI's lint commands give the same result as on `main`; the fix commit installs the same files as the final commit; the dom0 policy check of `tests/verify-split-gpg.yml` fails on `main` plus only the new check and passes on the final commit. This is on the proof page; the body doesn't need it.
- Untested: only Fedora 44 qubes; a dom0 rule doesn't depend on the template.
- Proof page: PROOF_URL
- Screenshot of the prompt with the Target list open, for the fold, with the line "Only `vault-gpg` is listed, and dom0 preselects no target.":
  `![dom0 prompt with the Target list open](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/85ba428b8125c6c40481463c59be9084511d050b/proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/02-prompt-target-list.png)`

## Decisive lines (one plain, non-bold fold per run below the Testing fold; quote only these, verbatim; lines starting with `#` are labels)

Before: package built from `main`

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

After: package built from this branch (prompt canceled, then accepted)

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

Normal use from work with this branch

```
$ qubes-gpg-client-wrapper --list-keys owner@example.org
list rc=0
$ qubes-gpg-client-wrapper --armor --detach-sign -u owner@example.org -o note.txt.asc note.txt
sign rc=0
$ qubes-gpg-client-wrapper --verify note.txt.asc note.txt
verify rc=0
2026-12-15T13:31:52+00:00 dom0 qrexec-policy-daemon[4112]: qrexec: qubes.Gpg+: work -> @default: allowed to vault-gpg
```

CI check: `tests/verify-split-gpg.yml` with the old rule and with this branch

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

## Limits

- The playbook is optional.
- gpg still warns that the imported key isn't certified; the check of the other client accepted the signature anyway, as `git verify-commit` does by default.
- Only Fedora 44 qubes were tested.

## References and last lines

- No issue exists for this, so there is no `Fixes` or `Related to` line.
- Don't write a disclosure or a model list: the lane adds the last sentence itself.
