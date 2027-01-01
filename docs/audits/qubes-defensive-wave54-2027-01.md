# Wave 54: qrexec, anaconda, the updates proxy, Split-GPG, Whonix and Salt formula fixes

This wave published 36 verified commits in 9 repositories, in two proof bundles. Bundle 1 holds 7 commits in 3 core `QubesOS/*` repositories, and Bundle 2 holds 29 commits in 6 repositories. Twenty-six commits are fixes and ten are tests.

No Qubes Security Bulletin follows from this wave, and no commit is presented as a security fix. Nothing ran on a Qubes OS system, so no impact on a real installation is claimed either way. The wave opened no upstream pull request, and both bundles stay in this tracker.

| Bundle | Where | Commits | Repositories |
|---|---|---|---|
| 1 | [qrexec, agent and anaconda](../../proofs/qubes-defensive-w54-qrexec-agent-anaconda-20270101/README.md), also as a [folder at commit f9acf2c](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/f9acf2cacd7667fb2293299a22387d52cf91d429/proofs/qubes-defensive-w54-qrexec-agent-anaconda-20270101) | 7 (4 fixes, 3 tests) | 3 |
| 2 | [Split-GPG, Whonix and Salt](../../proofs/qubes-defensive-w54-splitgpg-whonix-salt-20270101/README.md), also as a [folder at commit 7bbda79](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7bbda799317e8c45e3d777efac2a04d7fd9bfb51/proofs/qubes-defensive-w54-splitgpg-whonix-salt-20270101) | 29 (22 fixes, 7 tests) | 6 |

## Bundle 1: qrexec, the anaconda patch queue and the updates proxy

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-core-qrexec` | 4 | `qubesd_call2()` closed its socket twice, because the read helper had already closed it. In a process with other threads, the second `close()` could hit a descriptor that another thread had just opened. It now forgets the descriptor after the read, and a truncated reply sets `EPROTO`. `qrexec-daemon` also called `exit(1)` for a client whose descriptor had no slot in `clients[]`, which ended the daemon for that domain. It now logs the event, closes the new connection and keeps running. |
| `QubesOS/qubes-anaconda` | 1 | The encryption patch of the queue put a new property between the `@property` decorator and `ibft`. So `conf.storage.ibft` became a plain method, which is always true whatever the configuration file says. The fix restores the decorator. |
| `QubesOS/qubes-core-agent-linux` | 2 | The updates proxy checked a request's host string against a block list of only two plain addresses. Names such as `localhost` and spellings such as `127.1` or `0x7f000001` still reached services of the update qube that listen on loopback only. The list now covers the `127.0.0.0/8` range, `0.0.0.0`, the localhost names and the IPv6 forms, and the proxy listens on `127.0.0.1` only. The patterns match the whole host, so names such as `127.mirror.example.org` stay reachable. |

The anaconda fix has no test commit, because the repository has no test fixture. Its check script sits in the bundle.

## Bundle 2: Split-GPG, Whonix and four dom0 Salt formulas

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-app-linux-split-gpg` | 5 | `qubes.GpgImportKey` now imports a key only when a successful listing shows a public key and no secret key or subkey. Secret keys, mixed input, garbage and a failed listing are refused, and the photo viewer, directory manager and PIN entry program no longer run during the listing or import. The client wrapper accepts `-v` inside bundled short options, reads options after `--import` like `gpg` does, and refuses import options that would show or export keys. It also refuses a trailing option that lacks its argument. |
| `QubesOS/qubes-core-admin-addon-whonix` | 3 | The default NetVM and default disposable template are checked before use, so a gateway must provide network and a disposable template must be a workstation disposable template. Tags of dependent qubes now follow changes of the Whonix features. Creating a disposable from a template with a local feature no longer fails. |
| `QubesOS/qubes-mgmt-salt-dom0-update` | 3 | The package output parser accepts an at sign before the repo name and a tilde or caret in the release. It reads the output line by line, so a short banner or a trailing space no longer shifts the columns. |
| `QubesOS/qubes-mgmt-salt-dom0-qvm` | 9 | The qvm module passes argument lists to `run()` instead of joined strings, so values with spaces survive. It fixes the arguments of device attach and detach, accepts a device without options in a state, and no longer changes devices or preferences in test mode. The documentation of `qvm.features` now shows the form that works. |
| `QubesOS/qubes-mgmt-salt-base-topd` | 5 | `toputils` matches the saltenv on whole path segments, so a directory that merely ends in the name no longer matches. An unknown top is reported as not found, `status()` passes the right arguments, and `get_top()` reads enabled tops of other environments. |
| `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` | 4 | `qvm.usb-keyboard` fails and changes nothing when the keyboard pillar is missing. Before, it wrote both an allow and a deny rule and doubled the boot flag on a repeat run. `qvm.sys-audio` uses the configured qube name in the policy, and `template.jinja` no longer merges pillar keys into the qube settings. |

The `qvm.usb-keyboard` refusal without the pillar is intended, so an old invocation without a configured pillar now fails.

## What was left out

The two audits reported 16 items. Thirteen became fixes in Bundle 1 or 2. Three were dropped whole, and two sub-claims of fixed items were dropped too.

| Group | Why no commit |
|---|---|
| A wildcard `admin.vm.feature.Set *` rule in the paranoid-mode backup-restore policy of `qubes-core-admin` | It duplicates [QubesOS/qubes-issues#11501](https://github.com/QubesOS/qubes-issues/issues/11501), which is closed. |
| Two items in `qubes-app-linux-tor` | The repository is unmaintained. |
| The `repository-packages` listing of dnf5 and the include and require chain of `sys-gui` as audio VM | Neither can be checked here. The first does not reproduce offline, and the second needs a dom0. |
| Names that resolve to loopback through DNS (a gap that remains in the proxy fix) | A filter on the host string cannot see them. A check after resolution is needed, for example an `nftables` rule for the `tinyproxy` user, and it is not part of these commits. |

## Verification

Each fix check must fail on the base tree and pass on the patched tree. Both logs replay the exact trees and end in a passing summary.

| Run | Check | Result |
|---|---|---|
| Bundle 1, qrexec | A C check builds with gcc and clang and the sanitizers, on a socket pair that holds a canned reply. A daemon test opens `MAX_FDS+10` clients. | The socket closes 2 times before the fix and once after. The daemon exits before and stays up after, and all 49 socket tests pass. |
| Bundle 1, anaconda | All 47 patches of the queue are applied to the verified anaconda 41.35 tarball, before and after the fix. | A bound method before, a property that returns `False` for `ibft = False` after. |
| Bundle 1, updates proxy | `tinyproxy` 1.11.1 runs in private network and mount namespaces, with a unit test for the block list. | 32 failed checks before, 0 after. After the fix 11 mirror names and 6 spellings of a stand-in repository address still get `200`. |
| Bundle 2 | For each repository the final tests are copied onto the untouched base, run there and run again on the head. `pytest` 7.4.4, Python 3.12.3, Salt 3008.7, GnuPG 2.4.4. | 41 tests fail on the base, 13 pass on both and 54 pass on the head. None was skipped. |
| Bundle 2, packaging | `rpmbuild` with `check-files` on the five Python and Salt repositories, and, in the final review, `dh_install --fail-missing` on `QubesOS/qubes-app-linux-split-gpg`. | No unpackaged files in the five repositories. `dh_install` exited 0 on base and head, with deprecation warnings. |
| Commits | Author, committer and trailers of every commit, and `git diff --check` for Bundle 2. | Author and committer are the same account, no commit has a co-author trailer, and Bundle 2 has no whitespace errors. |
| Review | A reviewer from another model family read every patch and bundle text. | See the table below. |

The decisive lines:

```text
# Bundle 1, updates proxy before and after the fix
RESULT: 32 check(s) failed
RESULT: 0 check(s) failed
ALL CHECKS BEHAVED AS EXPECTED (pre-fix failing, post-fix passing)

# Bundle 2, Split-GPG and Whonix tests on the base, then on the head
========================= 6 failed, 2 passed in 17.69s =========================
============================== 8 passed in 16.50s ==============================
============================== 10 failed in 0.02s ==============================
============================== 10 passed in 0.02s ==============================
```

Both code reviews took three rounds and ended with a pass.

| Review | Rounds and outcome |
|---|---|
| Bundle 1 code | The first round failed. The proxy blocked valid mirror names, the truncated reply needed an error code, and the daemon test was not deterministic. The second failed because `verify.sh` still reported success after a failed `make clean` or a matcher error. The third replayed both cases and passed. |
| Bundle 2 code | The first round failed. A Salt dry run could assign a device, the VM formula could reconfigure existing Whonix qubes despite `force: false`, three test commits installed files missing from the package manifests, and the import check trusted an exit status only. The second failed because the Whonix addon could prevent disposable creation and Split-GPG still sent some preview requests to the importer. The third passed, with all 54 tests on the six heads. |
| Bundle texts | Each bundle text failed its first round and passed its second. The first Bundle 1 text had four factual blockers, for example a wrong pre-fix check count. The first Bundle 2 text had three scope errors in its verification and limitations sections. |

## What was not tested

- Nothing ran on Qubes OS. Bundle 1 used a socket-backend `qrexec-daemon`, a private network namespace and the anaconda source tarball in place of dom0 qrexec, an update qube and the installer. It ran no end-to-end test and built no package.
- Bundle 2 used `salt-call --local` against a modeled qube and scratch paths, and the 10 Whonix tests ran against the `test-packages` stubs of the repository. No dom0, qrexec, device change or boot was involved, and nothing shows a migration from an existing `rd.qubes.hide_all_usb` flag.
- Bundle 2's build host is offline, so there were no full package builds and no run of the `qvm-*` tools against a real dom0. The Split-GPG C build needs Qubes libraries, so only its test package was staged.
- The firewall test of the agent repository does not run on the build host, because the `qubesdb` module is missing. The base fails the same way as the head.
- All checks ran on one build host with KSM on. Nothing here measures timing or memory.

## Wave 53 update: two pull requests closed

On 1 January 2027 we closed two pull requests of Wave 53 to keep minor-priority pull requests off the maintainers' queues: [QubesOS/qubes-desktop-linux-xfce4-xfwm4#29](https://github.com/QubesOS/qubes-desktop-linux-xfce4-xfwm4/pull/29) and [QubesOS/qubes-core-admin-linux#260](https://github.com/QubesOS/qubes-core-admin-linux/pull/260). Both fixes are unchanged. The patches and proofs stay linked on the two open reports, [QubesOS/qubes-issues#11532](https://github.com/QubesOS/qubes-issues/issues/11532) and [QubesOS/qubes-issues#11533](https://github.com/QubesOS/qubes-issues/issues/11533). The [Wave 53 report](qubes-defensive-wave53-2027-01.md) describes both pull requests as they were when it was written.

## Result

No exploit was run against Qubes OS, and no Qubes OS security impact is confirmed. The 22 fixes of Bundle 2 and the 4 fixes of Bundle 1 are reliability or hardening changes with 10 test commits. The fixes were tested only in harnesses on plain Linux.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding for Bundle 1 | Gemini 4 Neon audited six repositories and reported five items. |
| Bug finding for Bundle 2 | Gemini 4 Carbon audited seven repositories and reported eleven items. |
| Patches, tests, verification scripts and the two bundle texts | Claude Sonnet 5.5, in three fix rounds for each bundle and two text rounds for each. |
| Code review of both bundles | GPT 6.3 Astra, in three rounds for each bundle. |
| Review of both bundle texts | Gemini 4 Neon, in two rounds for each. |
| This report | Claude Sonnet 5.5 wrote it. Gemini 4 Neon reviewed it. |
| Provider fallbacks and helpers | Every session that produced or reviewed the bundles ran on the one model named in its row, and none changed model. One review round of Bundle 1 started a Claude Sonnet 5.6 helper to polish its verdict, and its draft went unused. |

</details>

Written with AI assistance: Gemini 4 Neon reviewed this report as a cross-family check after Claude Sonnet 5.5 wrote it, and nothing in it was checked by hand.
