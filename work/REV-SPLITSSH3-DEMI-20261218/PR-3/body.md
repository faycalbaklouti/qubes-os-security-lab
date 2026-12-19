The attacker is a compromised client qube that the qrexec policy allows to use the vault's agent. It controls only its own qube and sends sign requests through the forwarded socket. The vault's agent restricts each key by confirmation at each use, destination host or lifetime. In a Fedora-based vault the agent service loads every key without these limits at each start. Shown on Qubes OS 4.3.2 with the shipped 1.1.0: after a Fedora 44 vault boot, a client qube signed with every restricted key without any of these limits.

On every template, `split-ssh add` and `split-ssh reload` also silently ignore existing but unreadable option files.

Both scripts used `-r` to check the option file. The service's script is labelled `lib_t`, so systemd runs it as `init_t`, which may stat files in the user's SSH directory but not read them. The test is false and the options are skipped.

The service and both commands now share one Python loader, `load-keys`. For an existing but unreadable option file, dangling link, directory or NUL byte, the loader names the file, reports the reason and skips the key. `split-ssh` stops at the first key that fails and exits non-zero. The service reports the error in its journal, skips that key and loads the others. Both did the same when ssh-add failed. The service runs `load-keys` through `runuser` as the vault user, so the option files are read in the domain that already reads the keys. The service now logs ssh-add's messages to its journal. The packages depend on python3.

The helper scripts' SELinux labelling remains an open issue.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 on bare metal, with throwaway clones of fedora-44-xfce (SELinux enforcing) and debian-13-xfce as vault and client, and packages built from each commit with the repository's spec, debian/ and PKGBUILD files. With the shipped 1.1.0 on Fedora 44 a client signed with all five test keys after a vault boot and `split-ssh reload` with a mode-000 option file exited 0; with this branch the `-c`, `-h` and linked keys are refused, the `-t 60` key is gone at 131 s, there are no AVC denials, and `reload` names the file and exits 1, on Fedora 44 and Debian 13 alike. With readable option files, both commands and a service restart load all five keys. The three new tests fail on the shipped package and pass on the branch. Without an askpass program, the service's agent refuses `-c` keys; I didn't test the real Ansible role or an SSH login to a real host with the `-h` key, and the Arch package was only built. Full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/85aed352a23ff33aaf09f0530e8cb1160428fe86/proofs/QubesOS__qubes-app-linux-split-ssh__3-r4/README.md

</details>

<details><summary>Before: shipped 1.1.0, Fedora 44 vault, after a vault boot</summary>

```
SELinux Enforcing; AVC denials this boot: 5
      1   avc:  denied  { read } for  comm="start-agent" name="id_confirm.ssh-add-option" dev="xvdb" scontext=system_u:system_r:init_t:s0 tcontext=unconfined_u:object_r:ssh_home_t:s0 tclass=file permissive=0
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Write signature to m.sig
  => SIGNED for the client
```

The `only-github`, `linked-options` and `no-options` keys sign the same way, and at 131 s the `lifetime-60s` key is still offered and still signs. `split-ssh reload work` with a mode-000 option file: `(exit 0)`, all keys added. The service restarted with a dangling option link: the key loaded, the journal names no file. Debian 13 applies the options, but `reload` and the service are silent in the same two cases.

</details>

<details><summary>After: this branch, Fedora 44 vault, after a vault boot</summary>

```
SELinux Enforcing; AVC denials this boot: 0
start-agent[794]: Identity added: /home/user/.ssh/identities.d/work/id_confirm (confirm-each-use)
start-agent[794]: The user must confirm each use of the key
start-agent[796]: Lifetime set to 00:01:00
$ ssh-keygen -Y sign -f k.pub -n test m   # key 'confirm-each-use'
Signing file m
Couldn't sign message (signer): agent refused operation
  => refused
```

`only-github` and `linked-options` are refused the same way, `lifetime-60s` and `no-options` sign, and at 131 s: `key 'lifetime-60s': not offered by the agent`. `split-ssh reload work` with the mode-000 file: `/home/user/.ssh/identities.d/work/id_confirm.ssh-add-option: Permission denied`, `(exit 1)`, `The agent has no identities.` The service restarted with a dangling option link: journal `.../id_confirm.ssh-add-option: No such file or directory`, that key absent, the other four present. Debian 13 gives the same results.

</details>

<details><summary>Test results</summary>

```
shipped 1.1.0, Fedora 44:     Ran 11 tests in 324.954s   FAILED (failures=3)   test_080, test_090, test_100
shipped 1.1.0, Debian 13:     Ran 11 tests in 276.888s   FAILED (failures=2)   test_090, test_100
fix commit alone, Fedora 44:  Ran 8 tests in 171.780s    OK
branch, Fedora 44:            Ran 11 tests in 232.057s   OK
branch, Debian 13:            Ran 11 tests in 189.803s   OK
new tests on the shipped package again, Fedora 44: Ran 3 tests in 135.973s  FAILED (failures=3)
```

</details>

Related to QubesOS/qubes-issues#11396

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds, Gemini 4 Neon and GPT 6.3 Astra cut and reviewed this text, and no step was checked by hand.
