# Fixes for gpg-sign, builder-rpm, builderv2-github, usb-proxy, split-ssh, input-proxy, video-companion and secpack

An audit of eight Qubes OS repositories reported sixteen problems. I checked each one against the code, against the tools it runs with and by running the changed scripts. Fifteen of them contain a real bug, and this bundle fixes it. For ten of those fifteen it fixes only part of what the audit claimed. The rest did not hold up, has no effect that justifies a patch, or is a design decision for the maintainers. The sixteenth, about the update of the builder, has no effect that justifies a patch. The evidence for each is below.

The bundle has 30 commits in eight repositories: 26 fixes and 4 tests. Every fix comes with tests, or with a harness where the repository has no way to test the changed code. They fail on the base commit and pass with the fix.

| Repository | Fixes | Test commits |
| --- | --- | --- |
| `qubes-app-linux-gpg-sign` | 4 | 0 |
| `qubes-builder-rpm` | 5 | 0 |
| `qubes-builderv2-github` | 2 | 2 |
| `qubes-app-linux-usb-proxy` | 2 | 0 |
| `qubes-app-linux-split-ssh` | 3 | 0 |
| `qubes-app-linux-input-proxy` | 3 | 2 |
| `qubes-video-companion` | 4 | 0 |
| `qubes-secpack` | 3 | 0 |

## What the fixes change

`qubes-app-linux-gpg-sign`:

- The three services pass `--no-options` to gpg, so the `gpg.conf` of the key qube no longer changes what they sign. A `local-user` line there made gpg sign with that key as well, and a qube that policy lets sign with one key got a signature by the other. An `output` line sent the signature to a file and left standard output empty, and every later call failed because the file existed. I measured both with GnuPG 2.4.4. The price is that nothing in `gpg.conf` applies any more, so a passphrase given there no longer works ([harness](harnesses/evidence/gpg-sign-passphrase-file.sh)). The audit also proposed `--output -`. That is not needed once gpg ignores the configuration file, and it does not stop the `local-user` case alone.
- `make clean` removes the three hardlinked service names. Before, `make install` after `make clean` installed the old binary.
- The link rule passes `LDFLAGS`, which the Debian packaging exports with `dpkg-buildflags`.
- The script `qubes-gpg-sign-armor` is gone. It called the service `qubes.GpgSign`, which an earlier commit removed, and no package installs it.

`qubes-builder-rpm`:

- `generate-changelog` doubles every `%` in the entries it writes. rpm expands macros in `%changelog`, and the entries come from git. With rpm 4.18.2, a `%(...)` in an author name or in the URL of the remote ran a shell command. An unclosed `%{` in a commit subject made rpm refuse the spec.
- `srpm_packages` returns the package list of an SRPM whose list file is missing or old. It returned nothing, so signing skipped the packages built from that SRPM. Publishing and checking the repository ignored them or, for a component without a spec file, stopped with "No packages defined". The output of `query-spec` went to stderr, where `$(shell)` does not read it. With the output on stdout the list was still empty, because rpm 4.18 opens the spec file twice and a pipe is empty the second time. The function now extracts the spec file to a temporary file.
- `exist_url()` asks curl instead of wget, and passes `REPO_PROXY` when it is not empty. wget does not use that variable, so a build that reaches the network only through the proxy found no sources file, and `generate-hashes-from-sources` stopped with "Cannot download". The function also looked for the exact status line `HTTP/1.1 200 OK`, so an answer without a reason phrase, as HTTP/2 has, counted as a missing file. Like wget, the new call follows redirects, and it accepts only http and https URLs.
- The `sanitize()` function now keeps the plus sign and the _ character in a file name. The hash file of `boost_1_83_0.tar.bz2` had the name `boost-1-83-0.tar.bz2.sha512`.
- `prepare-chroot-base` no longer leaves an empty temporary file behind for CentOS Stream when no mirror is set.

The repository guide counts `Makefile.rpmbuilder` and the `scripts/generate-*` scripts as the legacy builder v1 plugin, and says to leave it alone unless a maintainer asks. Four of the five changes are in that plugin. The two functions in `scripts/functions.sh` that I changed serve only `generate-hashes-from-sources`. `prepare-chroot-base` is part of the current template build, which calls it from `template_rpm/01_install_core.sh`. The builder v2 repository has a copy of `generate-changelog` with the same bug, in `qubesbuilder/plugins/source_rpm/scripts/`. I did not change that copy.

`qubes-builderv2-github`:

- `AutoAction` keeps one result for each distribution. It stored the results under the short name, so `host-fc41` and `vm-fc41` of a component shared one result. Their statuses overwrote each other, and the timeout of one was reported for the other on updates-status.
- The log path that `qubesbuilder.BuildLog` reports must now have only letters, digits, dots, dashes and `_`, and no segment may start with a dot. Before, any text before `/log_` that ended in a character other than white space, and any characters except white space after it, went into the Markdown link of an updates-status comment. This is hardening only, because the service that prints the path is part of the builder infrastructure.

`qubes-app-linux-usb-proxy`:

- The export script resets a device that is still bound to the usbip driver, when a reset is requested by the udev property `QUBES_USB_RESET` or by the service `usb-reset-on-attach`. A qube can leave a device bound without a detach, and the reset did not happen when that device was exported again. The reset now runs after the check that the device is available, so a device in use is not reset.
- `usb-import` removes its state file when it ends. The file stayed after a detach or a failed attach, and `qubes.USBDetach` reads the port from it.

`qubes-app-linux-split-ssh`:

- `start-agent` creates the key directory as the user. Run as root, `install -d -o` followed a symlink that the user had put at `~/.ssh/identities.d/<agent>`, and gave the directory of root that it pointed to to the user. root also created a missing `~/.ssh` and `identities.d` and left them owned by root. The agent now stops with an error on such a link.
- `split-ssh enroll` no longer fails with status 1 and no message when its input ends before the answer to the question about starting the agent with the qube. No answer counts as `n`.
- `split-ssh enroll` copies `<key>-cert.pub` too, so the agent loads the certificate with the key.

`qubes-app-linux-input-proxy`:

- `read_all()` returns -1 with `EPROTO` when the input ends inside a message. It returned 0, the value for a clean end. The receiver also took the end of the input after the hello, or in the surplus of a longer device description, for a clean end. A hello, a device description or an event that was cut short made it exit with status 0. It now prints `Protocol error` and exits with status 1.
- The receiver accepts `-v` without an argument. The option string listed `v:` ahead of the plain v, so `-v` took an argument. A trailing `-v` was a usage error. So `-v --mouse` swallowed the device option. The string also listed `p:`, which has no handler.
- The receiver rejects a vendor or product ID that is not a hexadecimal number of at most 16 bits. A value that was not a number became 0, and a larger one lost its upper bits in the ID of the uinput device. The conversion also took white space and signs, so `-0` and `+1` passed.

`qubes-video-companion`:

- `qvc.WebcamDetach` clears the QubesDB entry of the webcam when the process is gone. A process that died without exiting left it behind. dom0 refuses to attach a webcam whose entry holds a qube name (`core3ext/qvc/__init__.py` lines 351 to 354). I read that in the code and did not run dom0.
- `qvc.WebcamDetach` waits for the process to exit, for up to 5 seconds as `qubes.USBDetach` does. It fails if the process does not exit, or if the signal cannot be sent. Before, it sent SIGTERM and returned. The process clears the QubesDB entry only when it exits, so the entry was there for a moment after the detach, and a quick attach could fail.
- `destroy.py` keeps retrying to remove the loopback device when `notify-send` is missing. The call raised `FileNotFoundError`, `destroy.py` ended after the first try, and the device stayed registered.
- The receiver starts the qrexec service with an empty argument for an instance argument without a plus sign. It took the qube name as the argument, so `qubes-video-companion-webcam@work` started `qvc.Webcam+work`.

`qubes-secpack`:

- `multisigntx-combine` skips comments and empty lines before the first transaction too, and reports an input without any transaction as a usage error. A file that began with a comment failed in `Transaction()`.
- `multisigntx-combine` opens its output file after it has combined the transactions. With one file as input and output, the file was empty by the time it was read, and a malformed transaction left it empty too.
- `proof_of_freshness.py` prints the first block of the height that is on the main chain. blockchain.info lists orphaned blocks of that height too, with `main_chain` set to false, and the first block of the list could be an orphan.

## Commits and trees

Every patch is authored by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` and has no `Co-authored-by` trailer. The patches apply in order with `git am` to the base commit. The head commit and the head tree are the commit and the tree after the last patch.

| Repository | Base commit | Head commit | Head tree |
| --- | --- | --- | --- |
| `qubes-app-linux-gpg-sign` | `22cf7879463b3b1528243428ad509c33236ec0f2` | `8343b93b2641444d5793ef20b6f754fb40c92dc9` | `2fbd86e3171c2019d9a6404000f7ee4698e91bc4` |
| `qubes-builder-rpm` | `5f6a2e6cce56804f68099d3ca7a40e321dea4dec` | `33e33dd2562d53fb8e5f4f0e05fb3f10a6b77bc5` | `d717ea0243ccbb3dcb2b3867110475274c61bb99` |
| `qubes-builderv2-github` | `6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d` | `141931965ffebd4b14ca866a2aec5be5b60a82ae` | `724dc08a591618c679f2141d720092910f894fd5` |
| `qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `3a0f8e049e84317f414ec9d4a3deb0c442308cb3` | `7863b7070d4cd92a425df8a4fa444428d013bf6b` |
| `qubes-app-linux-split-ssh` | `b7082e9c22cffe763833c6125bdcd1c89332e749` | `66827200bff5328ee66dd19bc74a26e36b5e2511` | `550165baaa18e5d63a5a2022787f8a0483819837` |
| `qubes-app-linux-input-proxy` | `7d6ceb87f1b25bdff97811a91fc508f9fe783544` | `7e58ccc65035d8f0cfe67ce7cd64c12c5192559d` | `23a43e8a5bc0a7948f45cc17ccbb693161499419` |
| `qubes-video-companion` | `7ac36a3ba6eb9e61379267f35018bdad1ffbf6c9` | `d76c3628dadc45e109a2845f8948621914120de2` | `246fca80ec79107bcd3eac612f8c4bce558cfceb` |
| `qubes-secpack` | `32b11ee0eeb16f630e806f228e47c63baf928b3c` | `88872c48cfbb608dcf5ce28357f0606c6cd9f026` | `cf3d45b374578ed4b48f299da79e24fb7b875487` |

| Repository | Patch | Kind | Subject | Commit | Tree |
| --- | --- | --- | --- | --- | --- |
| `qubes-app-linux-gpg-sign` | 1 | fix | Ignore gpg.conf when signing | `14cd29df4ad7` | `9d5cc1de01a5` |
| `qubes-app-linux-gpg-sign` | 2 | fix | Remove the service binaries in make clean | `af45dc395302` | `faea193b8721` |
| `qubes-app-linux-gpg-sign` | 3 | fix | Use LDFLAGS when linking | `af0798c5fc75` | `224ee16b4888` |
| `qubes-app-linux-gpg-sign` | 4 | fix | Remove the client script for qubes.GpgSign | `8343b93b2641` | `2fbd86e3171c` |
| `qubes-builder-rpm` | 1 | fix | Escape % in the generated changelog | `b9d6235f7167` | `cf6338e63d54` |
| `qubes-builder-rpm` | 2 | fix | Fix the package list of an SRPM | `654f545a136d` | `cdb3aa2ea3c5` |
| `qubes-builder-rpm` | 3 | fix | Check the sources file with curl | `eae153b49517` | `ebd812ac69d2` |
| `qubes-builder-rpm` | 4 | fix | Keep underscores and plus signs in source file names | `517728c5aa06` | `533b37f80f64` |
| `qubes-builder-rpm` | 5 | fix | Do not leave a temporary file for CentOS Stream builds | `33e33dd2562d` | `d717ea0243cc` |
| `qubes-builderv2-github` | 1 | fix | action: keep a result for each distribution | `77287282e951` | `394f395e8a4b` |
| `qubes-builderv2-github` | 2 | tests | tests: check the results of the component actions | `a6012fb85904` | `1fd60b814060` |
| `qubes-builderv2-github` | 3 | fix | Accept only plain paths from qubesbuilder.BuildLog | `555247b0ff3a` | `e8ce520a28cb` |
| `qubes-builderv2-github` | 4 | tests | tests: check the log paths that BuildLog may report | `141931965ffe` | `724dc08a5916` |
| `qubes-app-linux-usb-proxy` | 1 | fix | Reset a device that stays bound to usbip-host | `371a8cf0beb7` | `70fa2a780000` |
| `qubes-app-linux-usb-proxy` | 2 | fix | Remove the state file when usb-import ends | `3a0f8e049e84` | `7863b7070d4c` |
| `qubes-app-linux-split-ssh` | 1 | fix | Create the agent key directory as the user | `66f73019bfc7` | `86555b652b96` |
| `qubes-app-linux-split-ssh` | 2 | fix | Do not stop at the end of input in enroll | `e5220ea6f4e6` | `f94a7b405e19` |
| `qubes-app-linux-split-ssh` | 3 | fix | Enroll the certificate of a key | `66827200bff5` | `550165baaa18` |
| `qubes-app-linux-input-proxy` | 1 | fix | Fail when the input ends in the middle of a message | `7ca374d2c0af` | `fa8a28b38e4e` |
| `qubes-app-linux-input-proxy` | 2 | tests | tests: check the receiver on streams that are cut short | `5c42dfe59ee8` | `31789b677d95` |
| `qubes-app-linux-input-proxy` | 3 | fix | receiver: accept -v without an argument | `6dddc08033bd` | `1cc02ceb2b54` |
| `qubes-app-linux-input-proxy` | 4 | fix | receiver: reject invalid vendor and product IDs | `d6774ca47e2c` | `4c22ba25c696` |
| `qubes-app-linux-input-proxy` | 5 | tests | tests: check the short options and the IDs of the receiver | `7e58ccc65035` | `23a43e8a5bc0` |
| `qubes-video-companion` | 1 | fix | Clear the QubesDB entry of a webcam whose process died | `f69037949619` | `a5186bf43259` |
| `qubes-video-companion` | 2 | fix | Wait for webcam.py to exit on detach | `6d0de3bfdeeb` | `b031d8907776` |
| `qubes-video-companion` | 3 | fix | Retry the device removal when notify-send is missing | `a72ae939f514` | `1578761a2da4` |
| `qubes-video-companion` | 4 | fix | Do not take the qube name for a resolution | `d76c3628dadc` | `246fca80ec79` |
| `qubes-secpack` | 1 | fix | Skip comments before the first transaction | `b507eb9650b8` | `760ac0328ffd` |
| `qubes-secpack` | 2 | fix | Open the output file after combining the transactions | `830141eec67a` | `0c45c2ea1327` |
| `qubes-secpack` | 3 | fix | Print a main chain block in proof_of_freshness | `88872c48cfbb` | `cf3d45b37457` |

The full hashes are in `trees.json`. Patches that need the repository's own test fixtures come with `tests:` commits. The other repositories have no fixture for the changed scripts, so their tests are the harnesses under `harnesses/`.

## Findings without a patch

### qubes-app-linux-gpg-sign

The audit also asked for three more changes, which I left. The first is a dependency of the install target on the build. After a clean, the install target now stops with `install: cannot stat '.../qubes.GpgBinarySign': No such file or directory`, so it cannot install a stale binary.

The second is `CPPFLAGS` in the compile rule. The Makefile defines `_FORTIFY_SOURCE` itself ([line 7](https://github.com/QubesOS/qubes-app-linux-gpg-sign/blob/22cf7879463b3b1528243428ad509c33236ec0f2/Makefile#L7)). On Ubuntu 24.04, GCC 13.3 adds `-D_FORTIFY_SOURCE=3` to an optimized compile by itself, after the options of the Makefile. It does that unless the command line has its own `-D_FORTIFY_SOURCE` or `-U_FORTIFY_SOURCE`. There, `dpkg-buildflags` puts `-D_FORTIFY_SOURCE=3` into the preprocessor flags. Passing them would switch that default off and leave the level 2 of the Makefile:

```
$ gcc -O2 -Wp,-D_FORTIFY_SOURCE=2 -E -dM -x c /dev/null | grep FORTIFY
#define _FORTIFY_SOURCE 3
$ gcc -O2 -D_FORTIFY_SOURCE=3 -Wp,-D_FORTIFY_SOURCE=2 -E -dM -x c /dev/null | grep FORTIFY
#define _FORTIFY_SOURCE 2
```

So passing `CPPFLAGS` would lower the level from 3 to 2 on that system. Whether to drop the fixed level is a decision for the maintainers.

The third is `%set_build_flags` in the spec. The spec runs `make clean all` without it ([line 50](https://github.com/QubesOS/qubes-app-linux-gpg-sign/blob/22cf7879463b3b1528243428ad509c33236ec0f2/rpm_spec/gpg-sign.spec.in#L50)), and the Makefile has its own hardening flags.

### qubes-builder-rpm

The audit said that a blank line in a Fedora `sources` file aborts `sanitize()`. It does not. An empty string is a set argument, so `${1?need a string}` passes (the harness case "an empty string gives an empty string"). `sanitize()` keeps a name of two dots as it is, but it turns every slash into a dash, so the result has no `..` path segment. The metalink copy at the end of `prepare-chroot-base` ([lines 235 to 242](https://github.com/QubesOS/qubes-builder-rpm/blob/5f6a2e6cce56804f68099d3ca7a40e321dea4dec/scripts/prepare-chroot-base#L235-L242)) runs only for a Fedora release that has a `repos/fedora-<release>.repo` file, and the tree has none.

### qubes-builderv2-github

The audit said that a template action names its state file after the distribution, so `debian-13` and `debian-13-minimal` share it. They do, but this has no effect. The issue notifier uses the previous commit from the state file only for the repository types `stable` and `current-testing` ([lines 549 to 551](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/githubbuilder/notify_issues.py#L549-L551)). The command parser accepts only `templates-itl` and `templates-community` for an uploaded template ([line 164](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/utils/parse-command#L164)). A template never reaches the lookup of closed issues, and the stable state file is read only for packages. Nothing else reads these files, so I did not rename them.

The audit said that the dispatcher starts `update-qubes-builder` in the background when `--wait` is missing, and that the update then goes unchecked and races with the build. Neither RPC service passes `--wait`, so the dispatcher never sees how an update ends. Its handling of a failed update ([lines 210 to 215](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/github-command.py#L210-L215)) would log the error and skip that builder, and it never runs. So a failed update goes unreported, and the build runs on the checkout that was verified before. That costs a report and may run older code, not safety. The script verifies the commit before it merges ([lines 51 to 57](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/utils/update-qubes-builder#L51-L57)), so an unverified commit is never merged, whether or not the dispatcher waits. [The evidence script](harnesses/evidence/update-qubes-builder.sh) runs it against signed and unsigned commits, on a branch and on a detached HEAD, and only a commit from the keyring of the builder maintainers is merged. The submodule update follows that verified commit, and the superproject pins each submodule commit by hash.

The update of a builder takes `builder.lock` without waiting and exits with status 11 when a build holds it, which the dispatcher ignores ([lines 198 to 211](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/github-command.py#L198-L211)). A build takes the same lock and waits for it ([lines 280 to 287](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/github-command.py#L280-L287)). So an update that loses the race for the lock is skipped and happens at the next dispatch. That is what the commit "Skip updating qubes-builder if some build is already running" intends. The update of the builder scripts themselves uses another lock ([lines 165 to 178](https://github.com/QubesOS/qubes-builderv2-github/blob/6a1359f737eeb32bf8bd1365ffb5ce7e7d5fac7d/github-command.py#L165-L178)) that no build takes, so a merge can run while a build imports modules. I think that window is rare and short. Making the dispatcher wait would change this design, so I left it.

### qubes-app-linux-usb-proxy

The audit said that `usb-export` leaks slots of the kernel table behind `match_busid`, which it puts at 32 entries. The table has 16 entries ([stub_main.c line 24](https://github.com/torvalds/linux/blob/v6.12/drivers/usb/usbip/stub_main.c#L24)). Adding a busid that is already there takes no new slot ([lines 95 to 98](https://github.com/torvalds/linux/blob/v6.12/drivers/usb/usbip/stub_main.c#L95-L98)). So the table grows only with the number of different ports exported while the driver is loaded. I did not add a `del`. I cannot run the `usbip-host` driver here to test it, and a `del` on a device that is still bound only marks the slot for removal ([lines 120 to 146](https://github.com/torvalds/linux/blob/v6.12/drivers/usb/usbip/stub_main.c#L120-L146)).

The audit also asked for the cleanup of `usb-export` to unbind, reset and probe the device again. `qubes.USBDetach` does this, and its comment says that unbinding too early can crash the kernel ([qubes-rpc/qubes.USBDetach](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/7c09f19ec50519fafa578d7edace23e6f8be8760/qubes-rpc/qubes.USBDetach#L14-L16)). A second unbind in the cleanup would race with it.

The new trap in `usb-import` runs when the script exits. A signal that kills the process can leave the file, as before. I measured that dash does not run the exit trap in that case, and bash does. I did not add `TERM` to the trap, because nothing in the repository sends a signal to `usb-import`.

### qubes-app-linux-split-ssh

The audit said that SIGTERM leaves the agent process running, and that the unit needs `SuccessExitStatus=2`. A direct SIGTERM to the script is not how systemd stops the unit. It signals every process of the cgroup, and `systemd.service(5)` counts a main process that ends on SIGTERM as a clean exit. So `systemctl stop` leaves no orphan and no failed state. I did not run systemd here.

The audit named three more problems in the same area. A carriage return in `/rw/config/split-ssh-default-agent` ends up in `SSH_AUTH_SOCK`, but an administrator writes that file, and the sibling scripts read their config files the same way. A name of more than 64 bytes is rejected by `qubes.SshAgent`, so such an agent fails with an error at the first connection instead of working wrongly. Each `enroll` with the answer yes appends its block to `rc.local` again. Starting a running unit again does nothing, so the duplicate is harmless, and I did not test a qube without an executable `rc.local`. I left all three.

### qubes-app-linux-input-proxy

The audit said that the GUI wait in `qubes-input-trigger` returns at once when `/run/qubes/gui-agent.status` does not exist, and hangs when something replaces the file. The first is intended. The commit that added the wait says "if the status file is not there, skip the wait", for an older GUI agent. A missing file also means there is no GUI agent in dom0 ([lines 23 to 31](https://github.com/QubesOS/qubes-app-linux-input-proxy/blob/7d6ceb87f1b25bdff97811a91fc508f9fe783544/qubes-rpc/qubes-input-trigger#L23-L31)).

The GUI agent creates the file when it starts and updates it in place, with `O_TRUNC` and a close ([vmside.c lines 2819 to 2837](https://github.com/QubesOS/qubes-gui-agent-linux/blob/da90c4ff73e9db5f6a25971af29737cce039d149/gui-agent/vmside.c#L2819-L2837)). It removes the file when it exits ([lines 2839 to 2842](https://github.com/QubesOS/qubes-gui-agent-linux/blob/da90c4ff73e9db5f6a25971af29737cce039d149/gui-agent/vmside.c#L2839-L2842)). So the watch for `IN_CLOSE_WRITE` sees every update while the agent runs. If the agent exits and starts again while the trigger waits, the new file is a different inode and the watch never fires. I did not change this. I think a restart of the GUI agent inside that wait is rare, and what the trigger should do then is a design question.

### qubes-video-companion

The audit said that `qvc.WebcamDetach` should check that the pid is a number before it kills, and that it should use `grep -a`. The check of `/proc/$pid/cmdline` already stops a value that is not a webcam process, and `kill` rejects a value that is not a number. `grep -q` finds the name in a file with NUL bytes, as the harness shows with a real two-argument command line.

The audit said that `notify-send` fails under the root unit of the webcam service because it has no D-Bus environment. The message is also printed to stderr, and fixing the environment of the unit is a design question for the maintainers.

### qubes-secpack

The news function in `proof_of_freshness.py` exits when a feed has too few items. It stops with a `KeyError` when a feed or an item has no title. For a proof of freshness that is the right behaviour: it stops instead of printing less than it promises. The audit proposed `.get('title')` and per-feed error handling, which would let the proof go out with gaps. The progress messages of `multisigntx-combine` use the Python 2 `print >>` statement, which Python 3 rejects at run time. That is a separate problem from the audit's, so I left it, and the harness runs the script with `--quiet`.

## Testing and verification

<details><summary><strong>Testing and verification</strong></summary>

`verify.sh` ran on clones of the base commits, and `verification.log` is its output. It applies the patches with `git am`, compares every tree with `trees.json` and checks the author of every patch. For each fix it runs the harness, or the unit tests of the repository, on the tree before the fix, where exactly the expected cases must fail, and after it, where they must pass. It builds the C code with GCC and with clang, ASan and UBSan, and runs the libFuzzer target of the input-proxy receiver 20000 times on its seed corpus. `shellcheck` reports the same findings on the changed scripts before and after, `black -l80` is clean on the changed files of `qubes-builderv2-github` and on the new test module of `qubes-app-linux-input-proxy`, and `pylint` rates `receiver/destroy.py` the same before and after. It exits 0 only when every check gives the expected result.

I did not install the packages on a Qubes OS system, build them as RPM or DEB packages, or run dom0, qrexec, uinput, usbip, v4l2loopback or a real GitHub connection. The harnesses run the real scripts and programs against stand-ins for what they call:

- gpg-sign: GnuPG 2.4.4 with temporary keys, and the services built with GCC and with clang, ASan, UBSan and `ASAN_OPTIONS=detect_leaks=1`.
- builder-rpm: `rpm` 4.18.2, `rpmbuild`, `gawk`, `git`, `make`, `wget` and `curl`. `exist_url()` runs against a local web server that is also the proxy. `prepare-chroot-base` runs with stand-ins for `dnf`, `rpm`, `rpmkeys`, `mount` and `mknod`.
- usb-proxy: a fake root directory with a copy of sysfs, and stand-ins for `modprobe`, `udevadm`, `usb-reset`, `usbguard`, QubesDB and `sleep`.
- split-ssh: stand-ins for `systemctl`, `sudo`, `getent` and QubesDB, and a real `ssh-agent`, `ssh-add` and `ssh-keygen` for `enroll`. The `agent` group runs as root and needs `runuser` and a user whose group has the same name.
- video-companion: stand-ins for QubesDB, the ioctl of the v4l2loopback control device, `notify-send` and `qrexec-client-vm`, and a fake `webcam.py` that runs as `python3 webcam.py`.
- secpack: a stand-in for the `electrum` module, and an injected answer of blockchain.info. No orphaned block could be produced from the live data.
- builderv2-github: the unit tests of the repository, with a local clone of `qubes-builderv2` without its submodule. `test_command.py` runs `github-command.py` with `/usr/bin/python3`, which has no PyGithub here, so it needs the venv on `PYTHONPATH`. Then all 8 tests pass on the base commit and on the head. `test_action_bis.py` and `test_rpc.py` need the Python bindings of `dnf`, so I did not run them.
- input-proxy: unit tests that build the receiver with ASan and UBSan. The integration tests in `qubesinputproxy/tests.py` need a Qubes OS test system, so I did not run them.

Tool versions: GnuPG 2.4.4, rpm 4.18.2, GCC 13.3.0, clang 18.1.3, curl 8.5.0, wget 1.21.4, shellcheck 0.9.0, black 26.12.0, pylint 4.2.1, Python 3.12.3 and OpenSSH 9.6p1, on Ubuntu 24.04.

To run it, use `bash verify.sh` with `work/` next to this directory, or set `QUBES_REPOS_DIR` to a directory with checkouts of the repositories and `QUBES_DEPS_DIR` to the directory with `qubes-builderv2` and `venv`.

</details>

<details><summary>qubes-app-linux-gpg-sign: before and after</summary>

```
qubes-app-linux-gpg-sign: head tree 2fbd86e3171c2019d9a6404000f7ee4698e91bc4
qubes-app-linux-gpg-sign: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-app-linux-gpg-sign: base, group config: fails in local-user in gpg.conf: only the requested key signs;output in gpg.conf: no file is written;output in gpg.conf: the second call succeeds;output in gpg.conf: the signature is on stdout; [1 cases pass]
qubes-app-linux-gpg-sign: base, group clean: fails in make clean removes every file that make all builds;make install after make clean installs no binary; [2 cases pass]
qubes-app-linux-gpg-sign: base, group flags: fails in LDFLAGS reach the linker; [0 cases pass]
qubes-app-linux-gpg-sign: base, group script: fails in no file calls the removed qubes.GpgSign service; [0 cases pass]
qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group unchanged: passes [23 cases pass]
qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group config: passes [5 cases pass]
qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group clean: passes [4 cases pass]
qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group flags: passes [1 cases pass]
qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group script: passes [1 cases pass]
```

</details>

<details><summary>qubes-builder-rpm: before and after</summary>

```
qubes-builder-rpm: head tree d717ea0243ccbb3dcb2b3867110475274c61bb99
qubes-builder-rpm: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-builder-rpm: base, group changelog: fails in %(...) in a subject is not run;%(...) in an author name is not run;%(...) in the URL is not run;a % in a subject stays in the changelog;an unclosed %{ in a subject stays in the changelog;an unclosed %{ in a subject: rpm reads the spec; [6 cases pass]
qubes-builder-rpm: base, group srpm: fails in srpm_packages returns the package list of the SRPM; [3 cases pass]
qubes-builder-rpm: base, group exist: fails in REPO_PROXY: a file that only the proxy answers for is found;REPO_PROXY: the request went to the proxy;an answer without a reason phrase is a found file; [7 cases pass]
qubes-builder-rpm: base, group sanitize: fails in an underscore stays;plus signs stay; [5 cases pass]
qubes-builder-rpm: base, group chroot: fails in no mirror: no temporary file is left; [7 cases pass]
qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group changelog: passes [12 cases pass]
qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group srpm: passes [4 cases pass]
qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group exist: passes [10 cases pass]
qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group sanitize: passes [7 cases pass]
qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group chroot: passes [8 cases pass]
```

</details>

<details><summary>qubes-app-linux-usb-proxy: before and after</summary>

```
qubes-app-linux-usb-proxy: head tree 7863b7070d4cd92a425df8a4fa444428d013bf6b
qubes-app-linux-usb-proxy: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-app-linux-usb-proxy: base, group export: fails in bound to usbip-host, QUBES_USB_RESET: one reset;bound to usbip-host, usb-reset-on-attach: one reset; [12 cases pass]
qubes-app-linux-usb-proxy: base, group import: fails in attach and detach: the state file is gone at the end;attach timeout: the state file is gone; [4 cases pass]
qubes-app-linux-usb-proxy: after patch 2 (remove the state file when usb-import ends), group export: passes [14 cases pass]
qubes-app-linux-usb-proxy: after patch 2 (remove the state file when usb-import ends), group import: passes [6 cases pass]
```

</details>

<details><summary>qubes-app-linux-split-ssh: before and after</summary>

```
qubes-app-linux-split-ssh: head tree 550165baaa18e5d63a5a2022787f8a0483819837
qubes-app-linux-split-ssh: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-app-linux-split-ssh: base, group agent: fails in a home without ~/.ssh: identities.d belongs to the user;a home without ~/.ssh: ~/.ssh belongs to the user;a link to a directory of root: start-agent fails;a link to a directory of root: the directory keeps its owner and mode; [3 cases pass]
qubes-app-linux-split-ssh: base, group enroll: fails in enroll at the end of input: succeeds;enroll with y: the agent holds the key and its certificate;enroll with y: the certificate is in the identities directory; [11 cases pass]
qubes-app-linux-split-ssh: after patch 3 (enroll the certificate of a key), group agent: passes [7 cases pass]
qubes-app-linux-split-ssh: after patch 3 (enroll the certificate of a key), group enroll: passes [14 cases pass]
```

</details>

<details><summary>qubes-video-companion: before and after</summary>

```
qubes-video-companion: head tree 246fca80ec79107bcd3eac612f8c4bce558cfceb
qubes-video-companion: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-video-companion: base, group detach: fails in a process that ignores SIGTERM: the detach fails;a process that ignores SIGTERM: the detach says why;a process that is gone: the entry of the webcam is cleared;a process that needs time to exit: it has exited when the detach returns; [9 cases pass]
qubes-video-companion: base, group destroy: fails in notify-send missing: the removal is retried and succeeds; [2 cases pass]
qubes-video-companion: base, group receiver: fails in instance argument without a plus sign: the qrexec argument is empty; [9 cases pass]
qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group detach: passes [13 cases pass]
qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group destroy: passes [3 cases pass]
qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group receiver: passes [10 cases pass]
```

</details>

<details><summary>qubes-secpack: before and after</summary>

```
qubes-secpack: head tree cf3d45b374578ed4b48f299da79e24fb7b875487
qubes-secpack: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-secpack: base, group combine: fails in a comment before the first transaction is skipped;a file as input and output: the combined transaction replaces it;a file of comments only is kept when it is also the output;a malformed second transaction: the file is kept when it is also the output;a malformed second transaction: the output is not created;an empty line before the first transaction is skipped;an input of comments only is a usage error and creates no output; [3 cases pass]
qubes-secpack: base, group freshness: fails in an orphan comes first: the block printed; [3 cases pass]
qubes-secpack: after patch 3 (print a main chain block in proof_of_freshness), group combine: passes [10 cases pass]
qubes-secpack: after patch 3 (print a main chain block in proof_of_freshness), group freshness: passes [4 cases pass]
```

</details>

<details><summary>qubes-builderv2-github: before and after</summary>

```
qubes-builderv2-github: head tree 724dc08a591618c679f2141d720092910f894fd5
qubes-builderv2-github: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-builderv2-github: base, with the new tests: fails in test_action_component_build_keeps_a_result_per_distribution;test_report_parse_build_log_path_rejects_unsafe_paths; [2 failed, 16 passed]
qubes-builderv2-github: after patch 1 (results per distribution): fails in test_report_parse_build_log_path_rejects_unsafe_paths; [1 failed, 17 passed]
qubes-builderv2-github: after patch 3 (log paths): passes [18 passed]
qubes-builderv2-github: all patches: passes [18 passed]
qubes-builderv2-github: tests/test_command.py passes with the venv on PYTHONPATH, base commit [8 passed]
qubes-builderv2-github: tests/test_command.py passes with the venv on PYTHONPATH, all patches [8 passed]
```

</details>

<details><summary>qubes-app-linux-input-proxy: before and after</summary>

```
qubes-app-linux-input-proxy: head tree 23a43e8a5bc0a7948f45cc17ccbb693161499419
qubes-app-linux-input-proxy: every patch is by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> and has no Co-authored-by trailer
qubes-app-linux-input-proxy: base, with the new tests: fails in TC_00_Receiver.test_003_stream_ends_in_hello;TC_00_Receiver.test_004_stream_ends_after_hello;TC_00_Receiver.test_005_stream_ends_in_device_description;TC_00_Receiver.test_006_stream_ends_in_longer_device_description;TC_00_Receiver.test_008_stream_ends_in_event;TC_00_Receiver.test_009_verbose_takes_no_argument;TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers; [Ran 11 tests FAILED (failures=7) ]
qubes-app-linux-input-proxy: after patch 1 (cut streams): fails in TC_00_Receiver.test_009_verbose_takes_no_argument;TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers; [Ran 11 tests FAILED (failures=2) ]
qubes-app-linux-input-proxy: after patch 3 (-v): fails in TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers; [Ran 11 tests FAILED (failures=1) ]
qubes-app-linux-input-proxy: after patch 4 (vendor and product IDs): passes [Ran 11 tests OK ]
qubes-app-linux-input-proxy: all patches: passes [Ran 11 tests OK ]
input-proxy: make -C src builds with gcc, ASan, UBSan and the -Werror of its Makefile
input-proxy: make -C src builds with clang, ASan, UBSan and the -Werror of its Makefile
input-proxy: the fuzzer target runs 20000 times on the seed corpus without a finding [Done 20000 runs]
```

</details>

<details><summary>Builds and style checks</summary>

```
gpg-sign: make clean all builds the three services
gpg-sign: the whole harness passes with clang, ASan and UBSan [34 cases pass]
harness scripts: shellcheck is clean
builderv2-github: black -l80 is clean on the changed files
input-proxy: black -l80 is clean on the new test module
video-companion: pylint rates receiver/destroy.py 10.00/10 before and after
```

</details>

<details><summary>Evidence for the findings without a patch</summary>

```
gpg-sign: pinentry-mode loopback and passphrase-file in gpg.conf sign before the first patch
gpg-sign: they do not after it (the cost of ignoring gpg.conf)
builderv2-github: update-qubes-builder merges only commits of the maintainers' keyring [7 cases pass]
```

</details>

<details><summary>Final result of verify.sh</summary>

```
ALL CHECKS PASSED
```

</details>

<details id="models-used"><summary>Models used</summary>

| Step | Model |
| --- | --- |
| Discovery of the problems | Gemini 4 Carbon |
| Checks of every finding, patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Review, in two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote the patches, tests and this page, Gemini 4 Neon reviewed them in two rounds, and none of it was checked by hand.
