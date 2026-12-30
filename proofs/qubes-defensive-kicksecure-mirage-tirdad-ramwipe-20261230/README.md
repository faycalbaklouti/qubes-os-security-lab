# Defensive fixes for six Kicksecure and MirageOS repositories

This directory has 10 patches for six repositories: helper-scripts, security-misc, ram-wipe and tirdad from Kicksecure, and mirage-qubes and mirage-xen from MirageOS. They fix 11 problems that a code audit found, and each patch is one commit. None of it has been sent upstream. None of these repositories has a test for these problems, so the directory `harnesses/` has programs that run the real scripts and code with stand-ins for the system around them. For every repository the checks fail on the base commit and pass with the patches.

The worst problem is in security-misc. A normal user can make any directory on a Kicksecure or Whonix machine writable for everyone with the sticky bit, and from there become root. It needs a second login session. The harness shows it with the real script.

## What each patch fixes

| Repository | What breaks | Fix |
|---|---|---|
| security-misc | `pam-namespace-init` runs as root at every session start, also for an instance directory that the user owns and changed since. A symlink named `.X11-unix` makes `install --directory --mode=1777` open up the target directory | Create the X11 folders only when pam_namespace says the instance directory is new |
| helper-scripts | `apt-get-update-kill-helper` stops whatever process has the pid from a stale pidfile, as root | Stop only a `/usr/bin/timeout` process, and remove the pidfile |
| helper-scripts | `minimum-unixtime-show` fails on an unbound variable when a `minimum-unixtime.override` file exists | Set the variable from the file |
| helper-scripts | `persistent_boot_cmdline` reads an unset variable and never finds the volume label | Split the boot command line |
| helper-scripts | `persistent_boot_cmdline` sources `/etc/default/grub/*`, so the hardening options of the drop-ins are lost | Source `/etc/default/grub.d/*.cfg` |
| ram-wipe | `wipe-ram.sh` says that the RAM wipe pass completed, although it only drops the page cache and the kernel erases memory only with `init_on_free=1` | Say it only with `init_on_free=1`, otherwise warn |
| tirdad | The DKMS build does not pass the target kernel, so it uses the headers of the running kernel | Pass `KERNELRELEASE=$kernelver` |
| mirage-xen | `gnttab_end_access` keeps the stale flags after a failed compare and swap, so a peer that maps the grant at the wrong moment makes it spin forever | Use the value that the swap returns |
| mirage-qubes | A `DATA_EXIT_CODE` message with fewer than four bytes raises `Invalid_argument`, and `Notification` reads the flow without a handler, so the unikernel stops. A longer message gives a wrong exit code | Treat it like any other unexpected message and close the connection |
| mirage-qubes | The GUI configure message declares 36 bytes and carries 20, and the window hints message carries 20 of 36, so qubes-guid reads into the next message | Declare the real length and send all nine fields |

## Checks

Run `REPOS_ROOT=/path/to/repos ./verify.sh` as root. It clones each repository at its base commit, runs the harness, applies the patches with `git am` and runs the harness again. It also checks the tree hash of `trees.json`, the one author and the absence of trailers. `verification.log` has the output of one run.

| Repository | Patches | Checks | Failed before | Failed after |
|---|---|---|---|---|
| helper-scripts | 4 | 10 | 6 | 0 |
| mirage-qubes | 2 | 11 | 6 | 0 |
| mirage-xen | 1 | 3 | 1 | 0 |
| ram-wipe | 1 | 5 | 4 | 0 |
| security-misc | 1 | 2 | 1 | 0 |
| tirdad | 1 | 1 | 1 | 0 |

The mirage-xen check stops at the first check on the base commit, because the function never returns. These lines from the log are the decisive ones.

```
security-misc before:
FAIL: the folder that a symlink in the instance points to keeps mode 755 (now 1777)
security-misc after:
ok: the folder that a symlink in the instance points to keeps mode 755 (now 755)

mirage-xen before:
gnttab_end_access() still spins after 1000 compare and swap calls
mirage-xen after:
ok: a grant mapped during the call is reported busy (returned 0 after 1 calls, flags 0x9)

mirage-qubes before:
FAIL: an exit status of 3 bytes ends the flow without an exception (exception:Invalid_argument("index out of bounds"))
mirage-qubes after:
ok: an exit status of 3 bytes ends the flow without an exception
```

The security-misc harness runs the real `pam-namespace-init` as root with the instance directory of a user bind mounted on `/tmp` in its own mount namespace, as pam_namespace does. The source of Linux-PAM shows that it runs the script for an old instance directory too, with 0 as the third argument. The mirage-qubes harness builds the real wire format, framing and qrexec modules against a scripted stand-in for vchan-xen. The mirage-xen harness compiles the real `gnttab_end_access` into a test program with a stand-in grant table in which the remote domain maps the grant right after the first read.

## Earlier work and overlap

The GUI encoders of mirage-qubes have more problems than these two messages, and none of them overlaps with this series. Four other problems are already in mirage-qubes issue 83 with our pull request 84, so this series does not repeat them. They are the newline that `read_line` keeps, the inverted clipboard length check, the `Not_found` for a 64 byte QubesDB path and negative frame lengths. No other bundle of ours touches these six repositories.

## What changes for users

- On Kicksecure and Whonix, a user whose instance directory exists before the patch gets no new X11 folders in an old instance. The folders are there from the first session after boot, and the instance directories live in `/run`, so a reboot starts new ones.
- `wipe-ram.sh` waits five seconds and prints a warning at shutdown when `init_on_free=1` is not on the kernel command line. It no longer says that the pass completed.
- `apt-get-update-kill-helper` stops only a process that runs `/usr/bin/timeout`.

## Left out on purpose

- mirage-xen has more lifecycle problems that need a decision of the maintainers. Cancelling a grant that a peer still maps puts the reference back in the free list. `with_grants` does not roll back after a partial failure. The event channel and unmap code asserts instead of raising. The ring initialization of XenStore and the `Memory.stat` overflow were not shown to hurt in practice.
- mirage-qubes has no frame size limit, which mirage-qubes issue 85 raises as a design question. The `MFNDUMP` encoder has no caller.
- security-misc: `IPCAllowedGroups=root plugdev` gives plugdev members the full USBGuard interface, but removing the group would break the notifier for them, so that is a decision of the maintainers. The `emerg-shutdown` power off on a failed `recvmsg` looks like the intended fail-safe. The `permission-hardener` abort on hardlinked targets and the `remount-secure` status file after a failed mount need a scratch root that the harness could not give them.
- helper-scripts: `find_wl_compositor` trusts the runtime directory of the compositor. That needs a design decision about what `gsudo-wl` may bind mount.
- tirdad: the SYN cookie sequence numbers stay unhooked and the random sequence numbers are not monotonic.

## Not checked

The checks ran on one Linux host, not on Qubes or in a Kicksecure or Whonix VM. No PAM stack ran, only the init script that it starts. No unikernel was built or booted and no Xen hypercall ran, because vchan-xen and mirage-xen cannot be built here, so their behavior is stood in for. DKMS did not run, `make -n` printed the build commands without running them. `wipe-ram.sh` did not run in a dracut shutdown environment, and the kernel parameter lookup is a stand-in of `getarg`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding the problems | Gemini 4 Carbon |
| Patches, harnesses, this page and all checks | Claude Sonnet 5.5 |
| Cross-family review of the patches, harnesses and this page | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote the fixes and checks, Gemini 4 Neon reviewed them, nothing by hand.
