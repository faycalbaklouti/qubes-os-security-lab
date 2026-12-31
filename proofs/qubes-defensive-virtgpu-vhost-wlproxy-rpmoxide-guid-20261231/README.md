# Defensive fixes for the Wayland proxy, the virtio-gpu backend, the vhost frontend, rpm-oxide and the GUI daemon

This directory has 30 patches for small bugs in five Qubes OS components. They cover the Wayland proxy and the virtio-gpu backend, the vhost frontend, the guest Wayland proxy, the RPM canonicalizer and the GUI daemon. 21 patches change code, and one of them only prepares a fix. 9 patches hold tests. Each fix is one commit, and the tests are in separate `tests:` commits. One test commit can cover more than one fix. The GUI daemon has no C test fixture, so its checks are C programs in `harnesses/guid`. I have not sent anything upstream.

The audit found no problem that is a security advisory for Qubes OS 4.3.2. Three of the five components are not in that release, because their packages are version 0.0.0. The other two, `qubes-rpm-oxide` and the GUI daemon, ship. Most of their bugs sit in error paths. One, the lost `log_level` of the GUI daemon config file, happens on normal startup.

| Repository | Base commit | Patches |
|---|---|---|
| qubes-virtgpu-host | `4a3912078bbf` | 7 fixes, 4 test commits |
| qubes-vhost-frontend | `66b7e6dffc3a` | 1 fix, 1 preparatory commit, 1 test commit |
| qubes-wl-cross-domain-proxy | `8824e1e575bf` | 3 fixes, 3 test commits |
| qubes-rpm-oxide | `7d453a288966` | 1 fix, 1 test commit |
| qubes-gui-daemon | `04fa479dd3b6` | 8 fixes |

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-virtgpu-host | A guest can create a Wayland object with id 0, the null object, and requests to id 0 then reach it | Reject id 0 |
| qubes-virtgpu-host | A guest can queue file descriptors without messages that take them, until the proxy has no descriptors left | Refuse to queue more than 256 |
| qubes-virtgpu-host | When the compositor shuts down its sending side, the proxy reads zero bytes again and again and its epoll loop never sleeps | Treat zero bytes as a closed connection |
| qubes-virtgpu-host | The kernel closes descriptors beyond the 28 that fit in one read, so the queued descriptors no longer match their messages | Fail the read |
| qubes-virtgpu-host | The padding bytes after arrays and strings hold data of earlier messages | Write zeros |
| qubes-virtgpu-host | The cross-domain worker uses ids 2 and 3 as epoll tokens, and the first two descriptors of a context get these ids | Start descriptor ids above the tokens |
| qubes-virtgpu-host | A fence on the channel ring of a context without a worker never signals, so the guest command waits for it | Return an error |
| qubes-vhost-frontend | A write to DriverFeatures ORs the word into the old value, so bits of an earlier negotiation never clear | Replace the selected word. A preparatory commit moves the update into a function so that a test can call it |
| qubes-wl-cross-domain-proxy | A client whose setup fails stops the event loop and disconnects every other client | Log the failure and go on |
| qubes-wl-cross-domain-proxy | A client that seals its shm pool against writes cannot create the pool | Map the pool read-only, because it is only read |
| qubes-wl-cross-domain-proxy | The padding bytes after arrays and strings hold data of earlier messages | Write zeros |
| qubes-rpm-oxide | `RPMPackage::read()` panics instead of returning an error when a multibyte UTF-8 character of the package name straddles byte 65 and the lead name differs | Cut bytes and convert them lossily |
| qubes-gui-daemon | `run_clipboard_rpc()` ignores an interrupted `waitpid()` and reads an unset status | Retry the call |
| qubes-gui-daemon | `evaluate_clipboard_policy_domU()` leaks two sockets when `fork()` fails | Close them |
| qubes-gui-daemon | A failed or short read of the clipboard file pastes the shortened text without an error | Compare the count with the size |
| qubes-gui-daemon | `ebuf_random_delay()` uses an unset value as the delay when `getrandom()` is interrupted | Retry, and exit on any other error |
| qubes-gui-daemon | `shm_segsz_mfns()` returns a size near `SIZE_MAX` for an empty MFN list or an offset past the pages | Return 0 |
| qubes-gui-daemon | The command line parser replaces `log_level` of the config file with its default | Set the default with the other config defaults |
| qubes-gui-daemon | `restart_guid()` returns after a failed `execv()` into code that uses the closed display and the freed vchan | Exit |
| qubes-gui-daemon | A failed write of a copied clipboard leaves the metadata and the source name of the previous copy | Clear the clipboard |

## What is left alone

These findings of the audit have no patch. I could not show them on this host, or a fix would risk more than it gains.

- The Wayland proxy keeps the listener for its compositor connection open for the whole session. The listener is an abstract Unix socket, and the audit found that every process in the same network namespace can connect to it while it lasts. A fix has to close the descriptor that stops the listener only after the compositor accepted the proxy's own connection. That needs a compositor to show, and none is installed here.
- `write_to_socket()` drops descriptors that do not fit in its control buffer. A Wayland message carries at most a few, so this cannot happen with the protocols the proxy speaks.
- In the virtio-gpu backend I left four things. Fenced commands from the cursor queue complete on the control queue. A destroyed context drops its pending fences. The blob size is not checked against its handle. The 64-bit blob id is cut to 32 bits. Each needs a renderer and live virtqueues. The `create_blob()` test that uses `&&` stays too, because I could not tell what it is meant to accept.
- In `qubes-vhost-frontend` I left the worker thread that gets a raw socket descriptor, the guest that stays registered after its first device failed, and the daemon exit on a non-numeric XenStore path. All three run only with Xen and XenStore, and the crate has no test fixture.
- In `qubes-wl-cross-domain-proxy` I left four things. The error of one client stops the whole event loop. A clipboard pipe blocks the loop. A pool that changes from zero-copy to copy loses its contents. A buffer handle leaks when an export fails. They need a virtio-gpu device.
- `qubes-rpm-oxide` writes every signature under the RSA tags, also an EdDSA or DSA one, and RPM uses the DSA tags for those when it signs. RPM 4.19.1 and 4.20.0 do not compare the tag with the algorithm when they verify. Their `lib/rpmvs.c` uses the algorithm only for the description and the sorting. I found no failing case, and a fix has to change `VerifyResult`, a public struct in the dom0 package path.
- In the GUI daemon `moveresize_vm_window()` can leak the property it reads if a window manager sets it with another length. Window managers set four values, as the EWMH specifies, so I could not show it.

## Behaviour changes

- The GUI daemon exits when `getrandom()` fails for another reason than a signal.
- `State::feed_client_data()` of `wl-proxy` fails when more than 256 descriptors would wait for a message.
- A guest that sends a fenced command on the channel ring of an uninitialized context gets an error response instead of a command that never completes.
- A client that asks for object id 0 gets the same error as for any other invalid id.
- At end of stream the compositor socket reports a closed connection, and the proxy stops with an error, as it does for a hangup.
- `log_level` in the config file takes effect. `-v` and `-q` still change it.
- A failed read of the clipboard file for a paste, and a failed write of a copy, show an error and clear the clipboard.
- The listening source of `wl-cross-domain-proxy` logs a failed client setup and accepts the next client.

## Limits of the checks

- Where it ran. A Linux workstation with rustc and cargo 1.101.0 and gcc 13.3.0. No Qubes OS installation, Xen, X server, compositor or virtio-gpu device was involved.
- Stand-ins in the GUI daemon harness. It compiles the real `xside.c` and `shmoverride.c`. It forces failures by replacing eight library calls when it links. These are the wait, fork, read, write and random-number calls of libc, the vchan read of the daemon, the display close of Xlib and one libnotify call. It works in a private mount namespace with an empty tmpfs on `/run`, which needs root or user namespaces. The daemon sets its signal handlers with `signal()`. I expect that glibc restarts `waitpid()` after such a handler, so an interrupted call is rare outside the harness.
- Unset values. The harness is built with `-ftrivial-auto-var-init=zero`, so the old read of an unset variable gives zero and the checks get a fixed result.
- Stable tools only. rustfmt ran on stable and ignored the nightly options of the `rustfmt.toml` of `qubes-virtgpu-host`.
- Problems that were already there. With rustc 1.101, `cargo clippy -- -D warnings` fails on the base of every Rust crate. `verify.sh` compares the clippy findings before and after and requires that none is added. The crate `qubes-rpm-oxide` forbids deprecated items but uses an integer method that rustc 1.101 deprecates, so it needs the flag `--cap-lints warn` here, also at the base. Two doc tests of `wl-proxy` fail at the base and are not part of the checks.
- Inline tests. The new Rust tests are `#[cfg(test)]` modules next to the code. The shape checker counts them as production lines, so its size warnings are larger than the fixes.
- Sign-off. No commit has a `Signed-off-by` line. The history of `qubes-virtgpu-host` and `qubes-vhost-frontend` carries them, so a person has to add them.

## How it was checked

`verify.sh` clones each repository at its base commit and applies the patches with `git am`. It compares every tree with `trees.json` and checks that reverting the series gives the base tree back.

For each Rust crate it then builds and runs the tests twice. On the patched tree all tests have to pass. On the patched tree with only the fix commits reverted, exactly the tests in `expected-base-failures.txt` have to fail. These are 7 tests for virtgpu-host, 3 for wl-cross-domain-proxy and 1 each for vhost-frontend and rpm-oxide.

The GUI daemon harnesses are built with `-Wall -Wextra -Werror`. The harness `test-guid` runs under AddressSanitizer with leak detection and UBSan. The harness `test-shm` tests `shmoverride.c` and runs under UBSan only. The library interposes `mmap` and `munmap`, which AddressSanitizer also does, so the two clash. Against the base tree exactly 9 checks fail and 1 control passes. Against the patched tree all 10 pass without a sanitizer report. A last step compares rustfmt and clippy output of the base and the patched tree and requires that nothing is added.

```
QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
```

The output is in `verification.log`. The file `style-check.log` holds the mechanical checks of the commit messages, of the commit shapes and of this page.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Audit of the code and review of the findings | Gemini 4 Neon |
| Patches, tests, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Cross-family review of the patches, the trees and this page, round 1 | Gemini 4 Neon |
| Fixes for the 3 items that round 1 found in `verify.sh` and this page | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of those fixes, round 2 | Gemini 4 Neon |

Gemini 4 Neon wrote none of the patches or text.

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches and this text, Gemini 4 Neon audited the code and reviewed the findings, the patches and this text, and nothing was checked by hand.
