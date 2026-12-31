# Defensive fixes for audio, vchan and udev scripts in four Qubes OS components

This directory has 14 patches for small bugs in the PipeWire and PulseAudio audio daemons, the Xen vchan library and two udev scripts. Each patch is one commit, and the harnesses run the real source files before and after. Nothing here has been sent upstream.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| qubes-gui-agent-linux | A malformed audio domain ID such as `5abc`, an empty string or `-1` parses as 0, so the module connects to dom0 | Return the error of `parse_number()` and reject a string without digits |
| qubes-gui-agent-linux | The audio domain ID given as a module argument is parsed but never stored, so the module still connects to dom0 | Store it, and fail the load when the argument is present but invalid |
| qubes-gui-agent-linux | Every module load leaks one timer file descriptor | Remove the third `timerfd` that nothing uses |
| qubes-gui-agent-linux | Freeing the module leaves its QubesDB watch in the main loop and never closes the connection | Remove the source from the loop, then call `qdb_close()` |
| qubes-gui-agent-linux | A failing QubesDB watch makes the init function return 1, a success value, after it freed its state | Assign the result before comparing it |
| qubes-gui-daemon | A failing `setup_control()` is not noticed, so a microphone command later passes a NULL handle to `qdb_write()` | Test for any non-zero result |
| qubes-gui-daemon | A cork or uncork command during a PulseAudio reconnect passes a NULL stream to libpulse, which aborts | Keep the cork state and skip the libpulse call without a stream |
| qubes-gui-daemon | `control_cleanup()` closes the QubesDB watch descriptor twice | Leave closing to `qdb_close()` |
| qubes-gui-daemon | After a reconnect the freed QubesDB state stays in the structure, and a drain interrupted by the disconnect blocks all later drains | Clear the pointers on cleanup and the flags at the session start |
| qubes-core-vchan-xen | A failed `libvchan_client_init()` leaks its handle, its XenStore and Xen control connections and their descriptors | Call `libvchan_close()` before returning NULL |
| qubes-core-vchan-xen | Closing a client that still waits for its server leaks the XenStore path | Free `xs_path` whether or not the vchan is connected |
| qubes-linux-utils | A partition of a loop device, such as `loop0p1`, is exported although its loop device is in a directory with `.qubes-exclude-block-devices` | Read the backing file from the parent device |
| qubes-linux-utils | A TAB in a udev property of a parent device, such as a filesystem label, lets `refresh_another()` run the next word as a command | Pass the properties to `env` as an array of whole lines |
| qubes-linux-utils | The check for an existing dmroot rule never matches, so every run rewrites the rule and triggers a udev change event | Pass `-E` to `grep` |

The audit rated none of these as a break of a Qubes OS isolation boundary. The audio daemons and the udev scripts run in one qube or in dom0 and handle values from that qube.

## What is left alone

- The USB proxy fixes of the same audit were done in an earlier wave. They are not part of this bundle.
- In the GUI daemon repository only `pulse/pacat-simple-vchan.c` changes.
- In the GUI agent repository only `pipewire/qubes-pw-module.c` changes.
- In the vchan repository the hunks are in `libvchan_client_init()` and in `libvchan_close()`. They do not overlap the empty-entry fix of the async finish function or the `@releaseDomain` watch code.
- In the utils repository only the two udev scripts change. The code that caches slave devices stays as it is.

The audit report lists more defects in the same files. These patches do not touch them.

- The PipeWire module never reads the QubesDB watch event in its callback.
- The PulseAudio daemon leaks its main loop on a reconnect and keeps stale stream event pointers.
- The `control_socket_fd` field of the PulseAudio daemon is now unused. Its header is outside the files this bundle may change.

## Limits of the checks

- **Stand-ins.** The harnesses compile the real source files, with the real libpipewire, libpulse and GLib, and replace Xen, XenStore, QubesDB, libvchan and the PipeWire daemon with in-process code. Nothing ran in a Qubes OS installation, on a real audio device or with a real udev.
- **Shell scripts.** The udev harnesses run a copy of each script. Its paths for sysfs and the helper commands point at a scratch directory, and stub commands replace the udev and QubesDB tools. The dmroot check stops before it needs a real block device.
- **Behaviour change.** An invalid audio domain argument now fails the module load. Before, the module fell back to the QubesDB value.
- **Build.** The harnesses are built with `-Wall -Wextra -Werror` and AddressSanitizer plus UBSan. The repositories' own Makefiles were not run, because they need the Xen, PipeWire and PulseAudio development packages of the target distribution.
- **Tests.** These components have no automated tests for the changed code, so there are no test commits. The programs in `harnesses/` take their place.

## How it was checked

`verify.sh` clones each repository and applies the patches to the recorded base commit. It compares each tree with `trees.json`. It reverts the patches to prove that the base tree comes back.

For each repository it then builds a harness against the base tree and against the patched tree. Each base run has to fail exactly the checks in `expected-base-failures.txt`. Each patched run has to pass all of them. The script also runs `bash -n` and `shellcheck` on the changed scripts.

The output is in `verification.log`. The file `style-check.log` holds the mechanical checks of the commit messages and of this page.

```
QUBES_REPOS_DIR=/path/to/checkouts ./verify.sh
```

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the bugs | Gemini 4 Neon |
| Patches, tests, harnesses, this page and all checks | Claude Sonnet 5.5 (`anthropic/claude-sonnet-5-5`) |
| Review of the patches and of this page | Gemini 4 Neon |

Gemini 4 Neon writes none of the patches or text.

</details>

Written with AI assistance: Gemini 4 Neon found the bugs and Claude Sonnet 5.5 wrote and checked the patches, and Gemini 4 Neon reviewed the patches and this page. Nothing was checked by hand.
