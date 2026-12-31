# Defensive fixes for user-sysmaint-split, gpg-bash-lib, usability-misc and four more Kicksecure repositories

This directory has 36 commits in seven Kicksecure repositories: 34 fixes and 2 tests. Each fix is its own commit, with the tests of gpg-bash-lib in separate commits. I have not sent anything upstream.

None of this is a Qubes OS security bulletin. The bugs sit inside one qube or in the supply chain of Kicksecure 18 and Whonix 18, and none of them crosses the boundary between qubes. Four groups matter most for integrity:

- A standalone qube that is cloned from a Kicksecure or Whonix template starts in a sysmaint session.
- gpg-bash-lib counts one signer several times and runs code from the working directory.
- `scurl-download` accepts plain `http://` URLs and downgrading redirects.
- The installer `dist-installer-cli` accepts a SHA512 list that does not name the downloaded image.

| Repository | Base commit | Head commit | Head tree |
|---|---|---|---|
| user-sysmaint-split | `d71381f1013915dc049b5905a8865b117bd98938` | `605316f42c3339fca6f53ce7fed9da69eb1c32f1` | `fb42ecb153a34117b5272853ffff097691441ee9` |
| gpg-bash-lib | `89911c32899f5c5eca8c36f686b0f2ef872dce65` | `115ebcd5c5ef24a64cf8857b07b2a2e211de534b` | `7e17765107c6303546433f636b5e8ede4a6fb1ec` |
| usability-misc | `a0b49c8aba95db6d7dfa4ef090f8ae4162b6cc97` | `93802ab0b7c9a05a996221eb891f33843a931a69` | `d6c364d4cef27dd1c9c2fb749f403f7a0e281214` |
| tor-control-panel | `1c65cc0f0bb1eb783bd1fafe2180692eead2b3d8` | `2c1673c4155ebc3f9b774a39ed90b52129883a14` | `7c66695f625d735183404f9cfeda2163586fff63` |
| anon-connection-wizard | `c0e4a55537f5afe78c4cc13c1fd845b82b6bd7d5` | `c0e4a55537f5afe78c4cc13c1fd845b82b6bd7d5` | `ea41b36c6342c4fdc1d65844582ab5c8104b7b8c` |
| repository-dist | `548edcdd0c7fa363b90753fc33d27c780e2ace59` | `b225562b5f33ef849aeb03b4216074555aefea82` | `149efb3ec1ca17275b3b7b78203a1a839a37d354` |
| anon-apt-sources-list | `887ce2f4d7758a9fdcb0805f568f88f69323883f` | `9d085af2d0304f1b5d4ac005bf14eb4c6aec3afa` | `f1f40e28155065d2adc910ef38366f7972ad108c` |
| msgcollector | `1bce9db1eacabfa6119f5ccf8b8e9caa24a1d19d` | `c4693cb6c663025da55661b08a399d5cec63a896` | `1bd1023e427261cbb309b39faed2c28a3716f8e6` |

The head commit is the last commit of the series as exported here. `git am --committer-date-is-author-date` gives the commits of the patches back with these hashes, and `verify.sh` compares both the commits and the trees. `anon-connection-wizard` has no patch. It is a transitional package, and its code is in `tor-control-panel`.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| user-sysmaint-split | A standalone qube cloned from a template boots into a sysmaint session, and every `qubes.PostInstall` run switches it back | Request `boot-mode.standalone-default=default`, and set the active mode only in a template |
| user-sysmaint-split | `remove-sysmaint-qubes` purges the package in a standalone qube, and the purge persists | Refuse when `/qubes-vm-persistence` is `full` |
| user-sysmaint-split | After the purge, an account with an empty password gets no passwordless root | Run `passwordless-root` for a locked or an empty password |
| user-sysmaint-split | A sysmaint session leaves `qubes.OpenInVM`, `qubes.ImgConvert` and `qubes.Filecopy` running as the sysmaint account | Add them to the list of blocked services |
| user-sysmaint-split | A blocked qrexec service writes to standard output, exits 0, and does not log when `notify-send` fails | Write to standard error, ignore a failing `notify-send`, exit 126 |
| user-sysmaint-split | `policy-rc.d` dies on fewer than two arguments and permits an empty action | Deny both |
| user-sysmaint-split | `policy-rc.d` denies reload, try-restart and force-reload of a running unit | Permit them like restart |
| user-sysmaint-split | `prerm` leaves the `policy-rc.d` alternative registered and its link dangling | Remove the alternative |
| gpg-bash-lib | `source_all` runs the modules of `./usr/libexec` in the working directory, and stops under `nounset` | Look only in `/usr/libexec` or in the directory that the caller sets |
| gpg-bash-lib | A signature by a subkey reports the subkey, so two subkeys of one person count as two signers | Report the primary key, and the subkey in a new variable. The trusted keys of `verify_bitcoind` are primary keys now |
| gpg-bash-lib | `verify_bitcoind` passes an archive that SHA256SUMS does not list, and goes on after a failed checksum | Check only the line of the archive with `--strict`, and end the script on failure |
| gpg-bash-lib | `verify_bitcoind` counts signatures that are too old or dated in the future | Count a signature when `alright_status` is true, with a ten year limit for release signatures |
| gpg-bash-lib | The temporary folder is deleted and created again under the same name, and a later call reuses that name | Use the folder that `mktemp` made and take a new one for the next call |
| gpg-bash-lib | In a key file with two keys, only the first key gets ultimate trust, and a signature by the second one crashes the library | Set the ownertrust of every primary key |
| gpg-bash-lib | The library calls an `error` command that does not exist | Define `gpg_bash_lib_function_error` |
| gpg-bash-lib | A valid signature is rejected when the user ID contains the word Error | Match the status keyword only |
| gpg-bash-lib | A file name with a space never matches `file@name`, because gpg writes `%20` | Decode the escapes, but not data with `%00` |
| gpg-bash-lib | `deinit` leaves an empty ERR trap when there was none, and replaces an earlier trap without `errtrace` | Reset the trap |
| usability-misc | `scurl-download` downloads `http://` URLs and follows a redirect from https to http | Pass `--proto =https` and `--proto-redir =https` |
| usability-misc | `check_hash` passes when the list names only an older image | Fail unless the list names the downloaded file |
| usability-misc | The installer reads `Enabled: no` stanzas of `debian.sources` as enabled | Skip a stanza with a false `Enabled` field |
| usability-misc | The installer looks for `oracle.asc` but installs `oracle-virtualbox-2016.asc` | Look for the installed name |
| usability-misc | `dnf config-manager` runs without `root_cmd` | Run it with `root_cmd` |
| usability-misc | After user-sysmaint-split is removed, the Polkit agent autostart file stays moved away | Put it back when the package is gone |
| tor-control-panel | A proxy line with an unbracketed IPv6 address and no port gets a wrong host and port 1 | Keep the whole address, in brackets |
| tor-control-panel | The writer prints an IPv6 proxy host without brackets, so the port becomes part of the address | Print it in brackets |
| tor-control-panel | `tcp-write-torrc` stops under pkexec, which sets `PKEXEC_UID` instead of the privleap variable | Read `PKEXEC_UID` too |
| tor-control-panel | `tcp-validate-torrc` prints `{str(torrc_path)}` instead of the path | Add the `f` prefix |
| repository-dist | `repository-dist --verbose`, `--transport` or `--repository` alone enable the repository | Require `--enable` or `--disable` |
| repository-dist | An empty options file makes `repository-dist-initializer` fail on every boot | Exit successfully |
| repository-dist | `repository-dist-wizard` does not depend on what it imports and runs | Depend on `python3-yaml`, `helper-scripts` and `repository-dist` |
| anon-apt-sources-list | `debian.sources` needs `apt-transport-tor`, `ca-certificates` and the Debian keyring, and the package does not depend on them | Add the three dependencies |
| msgcollector | `bash.bash_logout.anondist` kills whatever the process ID file holds, for example 0 | Kill only a positive integer, and read the file with a timeout |
| msgcollector | `tb_updater_gui.py` gives the icon a row span of 0 | Use 1 |

The tests of gpg-bash-lib are two commits. One passes the module directory to the existing unit tests, and one checks that `deinit` leaves no ERR trap.

## What is left alone

- `QubesOS/qubes-core-admin` accepts `qubes.FeaturesRequest` from a `StandaloneVM`. The check in `qubes/ext/core_features.py` only ignores qubes that have a `template` attribute, and a `StandaloneVM` has none. A process in a standalone qube can therefore still set `boot-mode.active` and add its own boot mode. The patches only change what the Kicksecure scripts request. A change in qubes-core-admin is a design question for its maintainers, so I did not write one.
- The `pkexec` fallback of `tor-control-panel` still has no Polkit policy, and the startup `pkexec /usr/bin/true` of `repository-dist-wizard` still asks twice.
- `dist-installer-cli-standalone` is generated, and its header says not to edit it, so no patch touches it. A build of the unchanged installer with the current `helper-scripts` already differs from the committed file by 143 lines. `verify.sh` builds the file from the patched installer and runs the checks of the installer functions on that result. The maintainers' next build has to carry the fixes into the committed file.
- gpg-bash-lib reports its own errors as before: a failed sanity check only stops the caller where the ERR trap runs, which Bash skips inside `if`, `&&` and `||`. `source_all` still returns 0 when it finds no module directory. A notation value of several status lines still keeps only the last line.
- The parser of `tor-control-panel` does not check an IPv6 host. A host with a missing bracket or a port that is not a number goes through, as any other text did before.
- A folder that the caller names with `gpg_bash_lib_input_temp_folder` is still deleted and created again, as the README of the library says.

## Behaviour changes

- `repository-dist` fails without `--enable` or `--disable`. A caller that passes only `--repository` or `--transport` gets the usage text.
- A blocked qrexec service exits with 126 and writes its message to standard error.
- A sysmaint session blocks three more qrexec services, and `remove-sysmaint-qubes` keeps the package in a standalone qube.
- `policy-rc.d` permits `reload`, `try-restart`, `force-reload` and `reload-or-restart` of a running unit, and denies a call without an action.
- `source_all` no longer reads `./usr/libexec`. A script that sources it from a source tree has to set `gpg_bash_lib_input_script_source_dir`.
- `gpg_bash_lib_output_fingerprint_in_hex` is the primary key. The fingerprint of the signing key is in `gpg_bash_lib_output_subkey_fingerprint_in_hex`.
- gpg-bash-lib decodes `%XX` escapes in notation values, and uses its own `gpg_bash_lib_function_error`.
- `verify_bitcoind` accepts signatures up to ten years old and no signature from the future.
- `scurl-download` refuses `http://` URLs.
- The proxy host field of `tor-control-panel` shows an IPv6 address in brackets, and the writer prints it in brackets.
- The icon of `tb_updater_gui.py` spans one row. Qt 5.15 reads a span of 0 like -1, so its cell used to cover every row of the dialog. I did not look at the dialog on a screen.

## Limits of the checks

- Where it ran. A Linux workstation with bash 5.2, GnuPG 2.4.4, ShellCheck, Python 3.12, curl 8.5.0 and OpenSSL 3.0.13. No Qubes OS installation, dom0, qrexec, Xen, Kicksecure or Whonix image, dpkg installation of the packages or display was involved, so nothing was tested on Qubes OS 4.3.2 itself.
- Fake commands. The scripts of user-sysmaint-split run with fake `qvm-features-request`, `qubesdb-read`, `accountctl`, `systemctl`, `notify-send` and `logger`. The `prerm` check uses the real `update-alternatives` with its own directories. The installer functions run with fake `root_cmd`, `dnf` and `log`. Copies of scripts point their absolute paths to a temporary directory.
- Real tools. The gpg-bash-lib checks use real `gpg` with keys and signatures that they generate. `scurl-download` runs with the real `wcurl` of the curl project (a copy is in `harnesses/usability-misc`) and real `curl` against a local HTTP and a local HTTPS server.
- Standalone installer. `verify.sh` builds it with the current `helper-scripts`, from the base and from the patched installer, and runs the same function checks on both builds.
- The row span is checked in the syntax tree of `tb_updater_gui.py`, because PyQt5 is not installed. I measured the Qt behaviour once with a scratch program, and `verify.sh` does not repeat it.
- Unit tests. Only gpg-bash-lib has tests in its tree. The tests of the other repositories live outside of them, so their checks are the harnesses in this directory. The test key of `verification` expires on 2020-12-12, which gpg rejects today. `verify.sh` runs the test with the expiry moved by 20 years, on the base tree, on the patched tree and on the patched tree without the fixes.
- Shape checker. Its size warnings are about the whole series of a repository. The largest commit changes 31 lines. The same-statement warning of gpg-bash-lib is the flag that remembers whether the last line was a `pub` line.
- The checks do not time anything or look at memory, so I did not look at KSM.
- No `Signed-off-by` or `Co-authored-by` line is in any commit.

## How it was checked

`verify.sh` clones each repository at its base commit, applies the patches with `git am --committer-date-is-author-date` and compares every commit and every tree with `trees.json`. It checks that reverting the series restores the base tree and that no commit has a trailer or a long line.

Then it runs the checks of each repository on the base tree and on the patched tree. On the base tree exactly the checks in `expected-base-failures.txt` of the harness have to fail, and on the patched tree all of them have to pass. It also compares the ShellCheck findings of the changed files, runs the unit tests of gpg-bash-lib, and builds the standalone installer from both installers and checks it.

```
REPOS_DIR=/path/to/checkouts ./verify.sh
```

The output is in `verification.log`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Audit of the code and the findings | Gemini 4 Carbon |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the size and structure of the patches | Gemini 4 Neon |
| Review of the behaviour of the new code | Gemini 4 Carbon |

Neither Gemini model wrote any patch or text. Gemini 4 Neon reviewed every commit in two independent rounds, and the second round found no defect in the code or the tests.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote patches and text, Gemini 4 Carbon audited the code and reviewed the patches, Gemini 4 Neon reviewed the patches, and nothing was checked by hand.
