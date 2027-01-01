# Four small fixes in qrexec, the anaconda patch queue and the updates proxy

These are four hardening and reliability fixes in three Qubes OS repositories, in seven commits. Each fix that can have a test has one, in a separate commit. None of them is presented as a security fix with a demonstrated attack, and they are not QSB candidates. The patches are in [`patches/`](patches/), and [`verify.sh`](verify.sh) replays them on the pinned base commits and runs every check.

| Repository | Base | Head | Tree |
|---|---|---|---|
| `QubesOS/qubes-core-qrexec` | `e0e9458` | `a19fb9618a83` | `770b36b61d5defb33293c3cda921d6416dfcdfdd` |
| `QubesOS/qubes-anaconda` | `388f85b` | `05a23c2e9978` | `a14c67f67709bcb0b27ef2a4b6af7921a8f33c36` |
| `QubesOS/qubes-core-agent-linux` | `b7b8208` | `1583d831422b` | `4cfe3939db82c0e892bb21cd6c9b42464d118153` |

Nothing has been pushed or sent upstream. The bundle stays in this tracker.

## What each fix changes

**qubes-core-qrexec, `qubesd_call2()` closed its socket twice** ([fix](patches/qubes-core-qrexec/0001-libqrexec-do-not-close-the-qubesd-socket-twice.patch), [test](patches/qubes-core-qrexec/0002-tests-check-that-qubesd_call2-closes-its-socket-once.patch))

`qubes_read_all_to_malloc()` already closes the descriptor it reads from, but `qubesd_call2()` kept the number and closed it again at its exit label. The second `close()` fails with `EBADF`. In a process with other threads it could close a descriptor that another thread had opened in between. The fix forgets the descriptor after the read. A truncated reply also returned `NULL` without setting `errno`, although the header says a failure sets it. It now sets `EPROTO`.

**qubes-core-qrexec, `qrexec-daemon` exited when it had too many clients** ([fix](patches/qubes-core-qrexec/0003-daemon-drop-a-client-when-there-are-too-many-do-not-.patch), [test](patches/qubes-core-qrexec/0004-tests-qrexec-daemon-survives-more-clients-than-it-ha.patch))

`clients[]` is indexed by file descriptor. A client whose descriptor is `MAX_CLIENTS` or more has no slot, and the daemon called `exit(1)` for it, which ended the daemon for that domain. The daemon now logs the event, closes the new connection and keeps running.

**qubes-anaconda, `StorageSection.ibft` lost its `@property`** ([fix](patches/qubes-anaconda/0001-Restore-property-on-StorageSection.ibft.patch))

The encryption patch of the queue added a new property between the decorator and the `ibft` method. The decorator stayed with the new property, so `conf.storage.ibft` became a plain method. Its value is a bound method, which is always true, whatever the configuration file says. The fix adds the missing decorator line to that patch. The repository has no test fixture, so this one has no test commit. The check script is [`tests/check_ibft.py`](tests/check_ibft.py) and is not part of the repository.

**qubes-core-agent-linux, the updates proxy filter missed loopback spellings** ([fix](patches/qubes-core-agent-linux/0001-tinyproxy-refuse-loopback-spellings-listen-on-127.0..patch), [test](patches/qubes-core-agent-linux/0002-tests-check-which-hosts-updates-blacklist-refuses.patch))

The updates proxy checks the host string of a request against a block list before it resolves the name. The list held only two plain addresses. Any qube with access to the updates proxy could still reach services of the update qube that listen on loopback only. The name `localhost` or a short spelling such as `127.1` was enough.

The fix adds patterns for the whole `127.0.0.0/8` range and for `0.0.0.0`, written as one number in decimal, hex or octal, or as two to four parts. It also covers the localhost names of `/etc/hosts`, the `.localhost` domain, and the IPv6 loopback and unspecified addresses with their IPv4-mapped forms. The patterns match the whole host. Names such as `127.mirror.example.org` and addresses outside the loopback range stay reachable.

The proxy now also listens on `127.0.0.1` only. The updates service connects to that address, and nothing else needs the port.

## How it was checked

Every check was run before the fix and after it. All checks behaved as expected, and the summary line of [`verification.log`](verification.log) reads `ALL CHECKS BEHAVED AS EXPECTED (pre-fix failing, post-fix passing)`.

| Fix | Before the fix | After the fix |
|---|---|---|
| `qubesd_call2()` | The socket is closed 2 times, and a truncated reply leaves `errno` 9 | Exactly 1 close for a valid and for two truncated replies, and truncation sets `EPROTO` |
| `qrexec-daemon` | With one admitted client and `MAX_FDS+10` more, the daemon exits with `too many clients ?` | The daemon stays up, frees the slots after the clients hang up and still serves old and new clients. All 49 socket tests pass |
| `StorageSection.ibft` | A bound method, printed as `<bound method StorageSection.ibft ...>` | A property that returns `False` for `ibft = False` |
| Updates proxy | 27 of 32 blocked `GET` hosts and 4 `CONNECT` requests bypass the filter, and the proxy answers on a downstream address (32 failed checks in total) | All 32 blocked hosts and 4 `CONNECT` requests get 403, and the proxy refuses the downstream address |

The C check builds with gcc and clang, `-Wall -Wextra -Werror -fsanitize=address,undefined`, and runs on a socket pair that holds a canned reply. The anaconda check applies all 47 patches of the queue to the anaconda 41.35 tarball, whose SHA-512 is verified, before and after the fix. The proxy check runs `tinyproxy` 1.11.1 in private network and mount namespaces. After the fix, 11 mirror names (10 that look like loopback) and 6 spellings of the stand-in repository address still get its `200`. The unit test for the block list covers the same cases, and the verifier rejects a run where a matcher error caused the failure. The check scripts are [`tests/check_updates_proxy.py`](tests/check_updates_proxy.py) and [`tests/check_ibft.py`](tests/check_ibft.py). `black -l80` passes on the two changed Python test files in `qubes-core-qrexec`. The neighbouring test of `qubes-iptables` passes.

Each commit has the author and committer `faycalbaklouti`, and the log shows it for all three repositories. The log checks for a `Co-authored-by` trailer only in `qubes-core-qrexec`, but a review of all seven commits found none. To repeat everything, put clones of the three repositories in one directory and run this:

```sh
BASES=<directory> bash verify.sh > verification.log 2>&1
```

The tool list is at the top of the script. It needs root for the namespaces. It builds the socket vchan library and downloads the anaconda tarball unless you point it at copies. [`MANIFEST.json`](MANIFEST.json) lists every commit with its finding, files and patch.

## What was not tested

- Nothing ran on Qubes OS. A socket-backend `qrexec-daemon`, a private network namespace and the anaconda source tarball stand in for dom0 qrexec, an update qube and the installer. There was no end-to-end run and no package build.
- All checks ran on one build host with KSM on. Nothing here measures timing or memory, so that does not change the results.
- Names that resolve to loopback through DNS are not caught by a filter on the host string. That needs a check after resolution, for example an `nftables` rule for the `tinyproxy` user. It is not part of these commits.
- The firewall test of the agent repository does not run on this host, because the `qubesdb` module is missing. The base fails the same way as the head.
- We claim no security impact. The proxy and anaconda fixes close real gaps, but no attack against a running Qubes OS was shown.

## Left out

The hunt found five items. Four have a fix here. The fifth was a wildcard `admin.vm.feature.Set *` rule in the paranoid-mode backup-restore policy of `qubes-core-admin`. It is skipped because it duplicates `QubesOS/qubes-issues#11501`, which is closed.

<details><summary>Commits</summary>

`QubesOS/qubes-core-qrexec`

- `b583f54e7f0f` libqrexec: do not close the qubesd socket twice
- `37ce47eb9478` tests: check that qubesd_call2() closes its socket once
- `883cabf3a00b` daemon: drop a client when there are too many, do not exit
- `a19fb9618a83` tests: qrexec-daemon survives more clients than it has slots

`QubesOS/qubes-anaconda`

- `05a23c2e9978` Restore @property on StorageSection.ibft

`QubesOS/qubes-core-agent-linux`

- `29d7a476eff8` tinyproxy: refuse loopback spellings, listen on 127.0.0.1 only
- `1583d831422b` tests: check which hosts updates-blacklist refuses

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the bugs | Gemini 4 Neon |
| Patches, tests, verification script and this text | Claude Sonnet 5.5, in three rounds |
| Code review, three rounds, with Rounds 2 and 3 on the exact trees that ship | GPT-6.3 Astra |
| Unused draft in an aborted first attempt of Round 3 | Claude Sonnet 5.6 |
| Cross-family review of this text | Gemini 4 Neon |

</details>

Written with AI assistance: models found the bugs, wrote the patches, tests and this text, and reviewed the code and text, and nothing was checked by hand.
