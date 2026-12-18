The attacker is a compromised client qube that the qrexec policy allows to use the vault's agent. It controls only its own qube and sends sign requests through the forwarded socket. The per-key limits the vault's agent enforces (confirmation at each use, one destination host, a lifetime) are what keep it from using the key freely. In a Fedora-based vault the agent service loads every key without these limits, at every vault boot when the agent is started at boot. Shown on Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault: after a vault boot a client qube signed with all five test keys, the `-c` key without any confirmation request, the `-h github.com` key for an unrelated purpose, and the `-t 60` key still 131 s later.

On every template, `split-ssh add` and `split-ssh reload` also load a key without its options when the option file exists but can't be read, and say nothing. DemiMarie asked that this be an error, and then that the loading move to Python.

Both scripts checked the option file with the shell's `-r` test before reading it. The service's script is labelled `lib_t`, so systemd runs it as `init_t`, which may stat files in `~/.ssh` but not read them; the test is false and the options are skipped.

The key loading is now one Python program, `load-keys`, installed next to the two helper scripts and used by both the service and `split-ssh add`/`reload`, so the option-file logic exists once. It reads a key's option file whenever the path exists. A file it can't read, a dangling link, a directory or a NUL byte in the options is an error: it prints the file and the reason and does not load that key. `split-ssh` stops at the first key that fails and exits non-zero; the service reports the error in its journal, skips that key and loads the others. The service runs `load-keys` through `runuser` as the vault user, so the option files are read in the domain that already reads the keys. ssh-add's messages now reach the service's journal; before, the service dropped them. The packages depend on python3.

The labelling of the helper scripts is unchanged, so the labelling half of the issue stays open.

[collapsed: Testing and verification]

[collapsed: Before: shipped 1.1.0, Fedora 44 vault, after a vault boot]

[collapsed: After: this branch, Fedora 44 vault, after a vault boot]

[collapsed: Test results]

Related to QubesOS/qubes-issues#11396

Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds and cut the text, and no step was checked by hand.
