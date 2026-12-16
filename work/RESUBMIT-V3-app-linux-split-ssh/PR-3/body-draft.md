Read .ssh-add-option whenever it exists [sec:mid]

A client qube that the qrexec policy lets use a vault's agent can sign with a key the user limited with `-c`, `-h` or `-t`, as if the key had no limits. These options are what keeps a compromised client from using a key freely; the key itself never leaves the vault. On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, the repository's own test_080 shows a key with `-c` signing without confirmation after the agent service loaded it.

The service loads every key without the options in its option file, at every start, so at every vault boot when the agent is started at boot. The script runs as `init_t` under SELinux, which can see files in `~/.ssh` but not read them, so the `-r` test before `cat` is false and the options are skipped. `cat` itself runs unconfined and can read them. On every template, `split-ssh add` and `split-ssh reload` have the same test and load a key without its options when the file exists but can't be read, and say nothing.

Both places now test only that the file exists and let the existing `cat` read it under `set -e`. A missing file still means no options. An unreadable file or a dangling link prints the file and the reason and stops the script before the key is loaded, as DemiMarie asked. For the service this means the unit fails and restarts every 5 seconds, so that agent offers no keys until the file is fixed; `split-ssh reload` leaves the agent with only the keys loaded before the bad one.

The SELinux labelling of the helper scripts is unchanged. Moving them or adding a file context changes paths the Ansible collection's tests check, so I think that is a separate change; I asked about it in the reply.

The second commit adds three tests: the service enforces `-c`, `split-ssh reload` fails on a mode-000 option file and on a dangling link, and the service fails on a dangling link and loads the key again once the link is removed.

<details><summary><strong>Testing and verification</strong></summary>

I ran the repository's tests on Qubes OS 4.3.2 with fedora-44-xfce (SELinux enforcing) and debian-13-xfce, with packages built from each commit. With the shipped 1.1.0 on Fedora, the three new tests fail and the 8 existing ones pass; with this branch all 11 pass on both templates, one skipped per run by setUp's own install check. The fix commit alone passes the existing 8 tests on a Debian 13 template. From a client qube after a vault boot, keys with `-c`, `-h github.com` and a linked `-c` option file are refused, the plain key signs, and the `-t 60` key is gone after 131 s; with a mode-000 option file `split-ssh reload` prints the `cat` error and exits 1; with a dangling link the client sees no identities until the link is removed. I did not test the real Ansible role (I copied its boot hook) or an SSH login to a real host with the `-h` key. A private key that is itself a link is still not loaded by the Fedora service, and a `-c` key loaded by the service is refused rather than confirmed, as it already is on Debian. Full logs: PROOF_URL.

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

This branch:

```
Fedora 44:  Ran 11 tests in 7828.451s  OK (skipped=1)
Debian 13:  Ran 11 tests in 6280.083s  OK (skipped=1)
```

Fix commit alone, Debian 13: `Ran 8 tests in 333.993s  OK`

Client qube, this branch:

```
cat: /home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied
agent refused operation
The agent has no identities.
```

</details>

Related to QubesOS/qubes-issues#11396
