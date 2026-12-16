Security grounds: an attacker who controls a client qube that the qrexec policy lets use a vault's split-ssh agent can sign with a key the user limited to confirmation, one host or a lifetime, as if the key had no limits. These limits are what keeps a compromised client from using a key freely, since the private key never leaves the vault. This needs qubes-split-ssh, an opt-in package, with option files in a Fedora vault, where SELinux enforcing is the default. On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, the repository's own test_080 showed a key with `-c` signing without confirmation after the agent service loaded it.

The service loads every key without the options in its option file. It does that at every start, so at every vault boot when the agent is started at boot. The script runs as `init_t`, which can see files in `~/.ssh` but not read them. So the `-r` test before `cat` is false and the options are skipped, while `cat` itself runs unconfined and can read them. On every template, `split-ssh add` and `split-ssh reload` have the same test, and they silently load a key without its options when the file exists but can't be read.

Both places now test only that the file exists and let the existing `cat` read it under `set -e`. A missing file still means no options. An unreadable file or a dangling link prints the file and the reason and stops the script before the key is loaded, as DemiMarie asked. For the service this means the unit fails and restarts every 5 seconds, so that agent offers no keys until the file is fixed. `split-ssh reload` leaves the agent with only the keys loaded before the bad one.

The SELinux labelling of the helper scripts is unchanged. Moving them or adding a file context changes paths that the Ansible collection's tests check, so I think that is a separate change. I asked about it in the reply.

The second commit adds three tests. The service enforces `-c`, `split-ssh reload` fails on a mode-000 option file and on a dangling link, and the service fails on a dangling link and loads the key again once the link is removed.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2 with fedora-44-xfce (SELinux enforcing) and debian-13-xfce and packages built from each commit, the shipped 1.1.0 fails the three new tests on Fedora. With this branch all 11 tests pass on both templates, with one test per run skipped by setUp's own install check, and the fix commit alone passes the existing 8 on Debian 13. From a client qube after a vault boot, keys with `-c`, `-h github.com` and a linked `-c` option file are refused, the plain key signs, and a mode-000 or dangling option file stops `split-ssh reload` and the service until it is fixed. I did not test the real Ansible role or an SSH login to a real host with the `-h` key. Full logs and the remaining limits: PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

Fedora 44, shipped 1.1.0:

```
AssertionError: 0 == 0 : the agent signed without confirmation
AssertionError: 0 == 0 : reload ignored: install -m 000 /dev/null
AssertionError: False is not true : the agent service did not fail on the option file
Ran 11 tests in 9538.721s
FAILED (failures=3)
```

This branch, Fedora 44 and Debian 13:

```
Ran 11 tests in 7828.451s
OK (skipped=1)
Ran 11 tests in 6280.083s
OK (skipped=1)
```

Fix commit alone, Debian 13:

```
Ran 8 tests in 333.993s
OK
```

Client qube, this branch:

```
Couldn't sign message (signer): agent refused operation
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied
The agent has no identities.
```

</details>

Related to QubesOS/qubes-issues#11396

Written with AI assistance: Claude Opus 5.5 wrote the patch and the tests and ran every build and test shown here on Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, GPT 6.3 Astra reviewed the plan, the patch and the text, the model that first found the bug was not recorded, and no step was checked by hand.
