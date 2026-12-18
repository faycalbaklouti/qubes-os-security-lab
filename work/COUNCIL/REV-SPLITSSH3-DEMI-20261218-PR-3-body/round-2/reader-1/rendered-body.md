The attacker is a compromised client qube that the qrexec policy allows to use the vault's agent. It controls only its own qube and sends sign requests through the forwarded socket. The vault's agent restricts each key by confirmation at each use, destination host or lifetime. In a Fedora-based vault the agent service loads every key without these limits at each start. After a Fedora 44 vault boot, a client qube signed with every restricted key without any of these limits.

On every template, `split-ssh add` and `split-ssh reload` also silently ignore existing but unreadable option files. DemiMarie requested an error here and a Python loader.

Both scripts used `-r` to check the option file. The service's script is labelled `lib_t`, so systemd runs it as `init_t`, which may stat files in the user's SSH directory but not read them. The test is false and the options are skipped.

The service and both commands now share one Python loader, `load-keys`. For an unreadable option file, dangling link, directory or NUL byte, the loader names the file, reports the reason and skips the key. `split-ssh` stops at the first key that fails and exits non-zero. The service reports the error in its journal, skips that key and loads the others. Both did the same when ssh-add failed. The service runs `load-keys` through `runuser` as the vault user, so the option files are read in the domain that already reads the keys. The service now logs ssh-add's messages to its journal. The packages depend on python3.

The helper scripts' SELinux labelling remains an open issue.

[collapsed: Testing and verification]

[collapsed: Before: shipped 1.1.0, Fedora 44 vault, after a vault boot]

[collapsed: After: this branch, Fedora 44 vault, after a vault boot]

[collapsed: Test results]

Related to QubesOS/qubes-issues#11396

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds, Gemini 4 Neon cut and reviewed this text, and no step was checked by hand.
