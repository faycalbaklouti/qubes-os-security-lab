An attacker controlling a client qube with qrexec access to the vault's split-ssh agent can sign without the key's confirmation, host or lifetime limits. The private key stays in the vault, but only these limits restrict its use by a compromised client. This requires the opt-in qubes-split-ssh package and option files in a Fedora vault, where SELinux enforces by default. On Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault, a service-loaded `-c` key signed without confirmation.

At every start, including vault boot when configured, the service loads every key without its options. The script runs as `init_t`, which can see files in `~/.ssh` but not read them. The `-r` check therefore skips the options even though `cat` runs unconfined and can read them. On every template, the same check makes `split-ssh add` and `split-ssh reload` silently ignore existing but unreadable option files.

Both scripts now check for existence and let `cat` read the file under `set -e`. A missing file still means no options. An unreadable file or a dangling link prints the file and the reason and stops the script before the key is loaded, as DemiMarie asked. The service fails and restarts every 5 seconds, offering no keys until the file is fixed. `split-ssh reload` leaves the agent with only the keys loaded before the bad one.

I asked separately about changing the helpers' SELinux labelling because moving them or adding a file context affects paths the Ansible collection's tests check.

Three new tests cover service enforcement of `-c`, reload failure on mode-000 files and dangling links, and service failure on a dangling link followed by recovery when it is removed.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11396

Written with AI assistance: Claude Opus 5.5 wrote the patch and the tests and ran every build and test shown here on Qubes OS 4.3.2, Claude Fable 5.1 wrote this text, GPT 6.3 Astra reviewed the plan, the patch and the text, the model that first found the bug was not recorded, and no step was checked by hand.
