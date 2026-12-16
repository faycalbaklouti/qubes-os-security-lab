An attacker controlling a client qube with qrexec access to the vault's split-ssh agent can sign without the confirmation, host or lifetime limits set for each key. The private key stays in the vault, but only these limits restrict its use by a compromised client. This requires the opt-in qubes-split-ssh package and option files in a Fedora vault, where SELinux enforces by default. On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, the repository's test_080 showed a service-loaded `-c` key signing without confirmation.

At every start, including vault boot when configured, the service loads every key without its options. The script runs as `init_t`, which can see files in `~/.ssh` but not read them. The `-r` check therefore skips the options even though `cat` runs unconfined and can read them. On every template, the same check makes `split-ssh add` and `split-ssh reload` silently ignore existing but unreadable option files.

Both scripts now check for existence and let `cat` read the file under `set -e`. A missing file still means no options. An unreadable file or a dangling link prints the file and the reason and stops the script before the key is loaded, as DemiMarie asked. The service fails and restarts every 5 seconds, offering no keys until the file is fixed. `split-ssh reload` leaves the agent with only the keys loaded before the bad one.

The SELinux labelling of the helper scripts is unchanged. I asked about it separately, because moving them or adding a file context affects paths the Ansible collection's tests check.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2 with fedora-44-xfce (SELinux enforcing) and debian-13-xfce and packages built from each commit, the shipped 1.1.0 fails the three new tests on Fedora. Both 11-test runs finished without failures, with one skip each from setUp's install check. The fix alone passed all 8 existing tests on Debian 13. From a client qube after a vault boot, keys with `-c`, `-h github.com` and a linked `-c` option file are refused, the plain key signs, and a mode-000 or dangling option file stops `split-ssh reload` and the service until it is fixed. I did not test the real Ansible role or an SSH login to a real host with the `-h` key. Full logs and the remaining limits: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b492b05148ebbe54e8b2770cb161738cad95260/proofs/QubesOS__qubes-app-linux-split-ssh__3-r3/README.md.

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
