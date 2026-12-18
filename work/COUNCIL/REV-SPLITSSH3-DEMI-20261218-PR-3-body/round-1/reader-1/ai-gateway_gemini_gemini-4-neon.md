1. This PR fixes a bug where the split-ssh systemd service on Fedora-based vaults silently skips per-key `ssh-add` option files at boot because of SELinux permissions, and where `split-ssh add` and `split-ssh reload` silently ignore unreadable option files on all templates. It consolidates key loading into a single Python program (`load-keys`) invoked via `runuser` by the service, turning unreadable or malformed option files into errors instead of loading keys without their restrictions. It also sends `ssh-add` messages to the service journal and adds a `python3` package dependency, while leaving helper-script SELinux labelling unchanged.

2. Two things go wrong today:
- For users of Fedora-based vaults whose split-ssh agent service starts at boot: the service script is labelled `lib_t` and runs as `init_t`, which can `stat` files in `~/.ssh` but cannot read them. Its shell `-r` check evaluates to false and silently skips every key's option file, loading all keys without their per-key limits (`-c` confirmation, `-h` destination host, `-t` lifetime). Any compromised client qube allowed by qrexec policy can then use those keys without those restrictions.
- For users on any template running `split-ssh add` or `split-ssh reload`: if a key's option file exists but cannot be read, the command silently loads the key without its options and prints nothing.
- In addition, the service currently drops `ssh-add`'s messages instead of logging them to the journal.

3. The change:
- Replaces the key-loading logic in both the service script and `split-ssh add`/`reload` with one Python program, `load-keys`, installed next to the two helper scripts.
- Reads a key's option file whenever the path exists instead of gating on `-r`.
- Treats an unreadable option file, a dangling symlink, a directory, or a NUL byte in the options as an error: prints the file and reason and does not load that key.
- Makes `split-ssh` stop at the first failing key and exit non-zero, while the service logs the error to its journal, skips that key, and loads the remaining keys.
- Runs `load-keys` from the service through `runuser` as the vault user so option files are read in the SELinux domain that already reads the keys.
- Lets `ssh-add`'s messages reach the service's journal.
- Adds a `python3` dependency to the packages.
- Leaves helper-script SELinux labelling unchanged (keeping that half of QubesOS/qubes-issues#11396 open).
- Not stated: how `load-keys` parses option-file contents into `ssh-add` arguments, how the service exit status behaves when a key is skipped, and which exact files or packaging manifests change.

4. Partially stated:
- Erroring on unreadable option files and moving key loading to Python were requested by DemiMarie.
- Putting the loader in one `load-keys` program keeps the option-file logic in one place.
- Invoking `load-keys` through `runuser` lets the service read option files in the SELinux domain that already reads the keys without changing script labelling yet.
- Not stated: why script labelling is left for a separate change instead of being fixed here, why `split-ssh` fails fast while the service skips failing keys, why those four specific error cases were selected over other file or syntax errors, and why adding a `python3` dependency is considered acceptable for vault templates.

5. Before merging, I would check or ask:
- How `load-keys` parses option files into `ssh-add` arguments (quoting, comments, whitespace, newlines, invalid syntax) and whether existing valid option files behave identically to the previous shell code.
- How existence and open checks are implemented so dangling symlinks reliably error, valid symlinks behave intentionally, TOCTOU races cannot silently drop options, and special files such as FIFOs cannot hang boot.
- How the service calls `runuser`: whether all `~/.ssh` access runs strictly as the unprivileged vault user, how `SSH_AUTH_SOCK`, `HOME`, and Python environment variables are handled, and what SELinux domain `runuser` transitions to when running a `lib_t` Python script from `init_t` in enforcing mode (with no AVC denials).
- Failure semantics: whether `split-ssh reload` drops existing keys before failing on a bad option file, and whether the systemd service exits 0 or non-zero when it skips a failing key so the failure is visible to the user.
- Whether interactive passphrase prompts (`SSH_ASKPASS` / TTY) still work in `split-ssh add`/`reload`, and whether exposing `ssh-add` messages to the journal changes stdout/stderr for CLI callers or logs anything unintended.
- Packaging and CI details: RPM and Debian dependencies on `python3`, installed path and permissions for `load-keys`, minimal template impact, and whether unit tests run cleanly without a live Fedora 44 vault.
- DemiMarie's review comments on the thread and a close manual audit of the full diff, since the disclosure notes that no step was checked by hand.

6. Sentences I skimmed or would have skipped:
- "The attacker is a compromised client qube that the qrexec policy allows to use the vault's agent." (Explains the basic split-ssh threat model I already know before saying what is broken.)
- "It controls only its own qube and sends sign requests through the forwarded socket." (Same background mechanics.)
- "The per-key limits the vault's agent enforces (confirmation at each use, one destination host, a lifetime) are what keep it from using the key freely." (Explains basic `ssh-agent` per-key limits to the package maintainer.)
- "Shown on Qubes OS 4.3.2 with the shipped 1.1.0 in a Fedora 44 vault: after a vault boot a client qube signed with all five test keys, the `-c` key without any confirmation request, the `-h github.com` key for an unrelated purpose, and the `-t 60` key still 131 s later." (Once the previous sentence says options are skipped, it is obvious `-c`, `-h`, and `-t` will not apply; this reads like test narration that belongs in the collapsed testing section.)
- "Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text (from a fact sheet) and ran every build and test shown here on Qubes OS 4.3.2, Claude Opus 5.5 did the reading and the SELinux analysis, GPT 6.3 Astra reviewed the plan, the code and the final tree in four rounds and cut the text, and no step was checked by hand." (I notice the AI-assistance prefix and the "no step was checked by hand" tail, and skim past the internal model-by-model workflow and round count in the middle.)

7. Yes. SELinux transitions through `runuser` from an `init_t` service executing a `lib_t` Python helper are easy to get subtly wrong, so I would open it to check whether SELinux was enforcing with no AVC denials, whether Debian and normal-use cases (keys without option files, `add`/`reload`, passphrases) were tested alongside Fedora 44 boot, and what untested scope remains, especially since no step was checked by hand.
