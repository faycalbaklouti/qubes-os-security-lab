# Audit update 30 December 2026: Wave 25, Whonix, Kicksecure and MirageOS

We read 11 repositories of the Qubes-Whonix, Kicksecure and MirageOS ecosystem on 30 December 2026 and found no Qubes security bulletin. The audit turned up 24 defensive bugs, and all of them now have patches. 43 patch files in two proof bundles cover them. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system.

The worst bug is in `onion-grater`, the filter that sits between a Whonix-Workstation and the Tor control port on `sys-whonix`. A Workstation can put a NUL byte (`0x00`) into an `ADD_ONION` line. Python cuts nothing at that byte, but the C code in Tor stops reading there. So the filter rewrites one target and Tor creates an onion service for another. The [model list](#models-used) names every model.

| Bundle | Repositories | Bugs | Patch files | Commit |
|---|---:|---:|---:|---|
| [qubes-defensive-whonix-oniongrater-tor-proxy-20261230](../../proofs/qubes-defensive-whonix-oniongrater-tor-proxy-20261230) | 5 | 13 | 33 | `737478da5f91` |
| [qubes-defensive-kicksecure-mirage-tirdad-ramwipe-20261230](../../proofs/qubes-defensive-kicksecure-mirage-tirdad-ramwipe-20261230) | 6 | 11 | 10 | `8e3f6679a` |

## Why nothing went to qubes-issues

We filed nothing on `QubesOS/qubes-issues`. That tracker only gets verified security impact on shipped Qubes OS. The NUL byte bypass is real, but it only works when an administrator has turned on an opt-in `ADD_ONION` profile such as `40_bisq.yml`. A default `sys-whonix` loads no such profile, so a default setup is not affected. The bug stays in our tracker while upstream submissions are paused. The other 23 bugs are defensive fixes with no demonstrated boundary break.

## The NUL byte bypass

We ran a real `Tor 0.4.9.11` without network and a relay that records what the filter sends to Tor. The filter ran with the real Bisq profile. All of it ran in its own network namespace. These lines show the result.

```
before:
info: reply to the NUL byte line: '250-ServiceID=...'
info: onions/current after it: 1 onion service(s)
info: ADD_ONION line onion-grater sent to tor: b'ADD_ONION NEW:ED25519-V3 Port=81,198.51.100.77:8888\x00,10.137.0.15:9999'
after:
info: reply to the NUL byte line: '510 Command filtered'
info: onions/current after it: 0 onion service(s)
info: ADD_ONION line onion-grater sent to tor: None
```

The plain `ADD_ONION NEW:ED25519-V3 Port=81,9999` still creates one onion service, and `onion-grater` rewrites its target to the address of the client. Tor was offline, so no onion service was reached through the Tor network. The first patch answers `510 Command filtered` to any line with a byte outside printable ASCII and tab, which closes the bypass for every profile.

## Track 1: Whonix

We read 5 repositories line by line. 13 bugs have 33 patches.

| Repository | What goes wrong | Fix | Patches |
|---|---|---|---:|
| `Whonix/onion-grater` | The NUL byte bypass above. The `ADD_ONION` rules take keys and ports as `\S+`. `40_bisq.yml` sends the HsDir to the client. One client can delete the detached onion of another. Circuit rules stay on without `tor-browser-mode`. The merger reads old key names. A lower-case command ends the session. Connections to Tor and their number have no limit | Reject odd bytes, match exact keys and ports, redact the HsDir, track the owner of each detached onion, use the current key names, limit connections | 11 |
| `Whonix/anon-gw-anonymizer-config` | `anon-auth-autogen` on Qubes points the onion service at the gateway. Authentication keys are readable by other users for a moment. `anon-gw-leaktest` leaves capabilities on `dumpcap`. The AppArmor profile of Tor can write `torrc.d`. `anon-verify` and `torrc-parser` misparse files | Require `ip=` on Qubes, set umask 077, restore capabilities, allow read only, fix the parsers | 6 |
| `Whonix/anon-ws-disable-stacked-tor` | A unit runs `state-files` as root in folders that `debian-tor` owns, so a symlink there makes root overwrite files. The dummy tor reads commented directives and passes unchecked ports to `socat`. `tor.anondist` drops its arguments | Run as `debian-tor`, read the first real directive, accept ports 1 to 65535, pass `"$@"` | 4 |
| `Whonix/uwt` | `curl.anondist` and `dnf-3.anondist` run without the Tor proxy when the probe fails and miss attached options. `time_privacy` races on its counter files. `uwt_settings_show` prints a syntax error | Exit with an error, match the attached forms, hold `flock`, declare the arrays | 7 |
| `Whonix/qubes-whonix` | `qvm-sync-clock.anondist` is installed but not displaced. `replace-ips` edits a `.anondist.base` file and its two passes can swap the wrong addresses. `qubes.SetDateTime.anondist` reads an unbounded line | Add the displace entry, edit only the `.anondist` file, read at most 64 printable characters | 5 |

Our pull requests 14 and 16 on `onion-grater` and pull request 11 on `qubes-whonix` stay valid. The series merges cleanly with each of them in either order.

## Track 2: Kicksecure and MirageOS

We read 6 repositories line by line. Four ship in Qubes OS R4.3. `mirage-qubes` does not. 11 bugs have 10 patches.

| Repository | What goes wrong | Fix | Patches |
|---|---|---|---:|
| `Kicksecure/security-misc` | `pam-namespace-init` runs as root at every session start. A symlink named `.X11-unix` in an instance directory makes it set mode 1777 on the target, so a user can open up any directory | Create the X11 folders only when the instance directory is new | 1 |
| `Kicksecure/helper-scripts` | `apt-get-update-kill-helper` stops any process with the pid of a stale pidfile. `minimum-unixtime-show` fails on an unbound variable. `persistent_boot_cmdline` never finds the volume label and sources the wrong grub path | Stop only `timeout`, set the variable, split the command line, read `grub.d/*.cfg` | 4 |
| `Kicksecure/ram-wipe` | `wipe-ram.sh` says the RAM wipe completed when it only dropped the page cache | Say it only with `init_on_free=1`, else warn | 1 |
| `Kicksecure/tirdad` | The DKMS build uses the headers of the running kernel | Pass `KERNELRELEASE=$kernelver` | 1 |
| `mirage/mirage-xen` | `gnttab_end_access` keeps stale flags after a failed compare and swap, so a peer that maps the grant at the wrong moment makes it spin for ever | Use the value that the swap returns | 1 |
| `mirage/mirage-qubes` | A short `DATA_EXIT_CODE` message raises `Invalid_argument` and stops the unikernel. The GUI configure message declares 36 bytes and carries 20 | Close the flow, declare the real length | 2 |

The `security-misc` harness runs the real `pam-namespace-init` as root in its own mount namespace.

```
security-misc before:
FAIL: the folder that a symlink in the instance points to keeps mode 755 (now 1777)
security-misc after:
ok: the folder that a symlink in the instance points to keeps mode 755 (now 755)
```

## Defensive bundles

Each patch fixes one defect, and none of these repositories has a test for these problems. So each bundle has harnesses that run the real scripts and code with stand-ins for the system around them. Every check fails on the base commit and passes with the patches. The patches of one repository apply in order.

| Repository | Base commit | Final tree | Patches | Failed before | Failed after |
|---|---|---|---:|---:|---:|
| `Whonix/onion-grater` | `347c8f0af8c7` | `96f3fb2d017f` | 11 | 23 of 30 | 0 |
| `Whonix/anon-gw-anonymizer-config` | `d498a4a66076` | `b2b7329ee889` | 6 | 15 of 23 | 0 |
| `Whonix/anon-ws-disable-stacked-tor` | `37207d14f1bf` | `0684da623819` | 4 | 14 of 16 | 0 |
| `Whonix/uwt` | `5f4303700bd4` | `bc9b62d7f7ba` | 7 | 16 of 22 | 0 |
| `Whonix/qubes-whonix` | `f4176a737239` | `5ada13f3856e` | 5 | 6 of 10 | 0 |
| `Kicksecure/helper-scripts` | `12ff21692665` | `9dbf43dce307` | 4 | 6 of 10 | 0 |
| `Kicksecure/security-misc` | `3e4f1daed7ed` | `b3c816f9723b` | 1 | 1 of 2 | 0 |
| `Kicksecure/ram-wipe` | `0ace45d5c014` | `b2554a800e1e` | 1 | 4 of 5 | 0 |
| `Kicksecure/tirdad` | `abf518dcdd98` | `b57b0344b959` | 1 | 1 of 1 | 0 |
| `mirage/mirage-qubes` | `9196ab92f6d7` | `cea714589edf` | 2 | 6 of 11 | 0 |
| `mirage/mirage-xen` | `be1cb7e5fdf6` | `813b7c84b1e6` | 1 | 1 of 3 | 0 |

## What changes for users

- A Whonix client without a matching `onion-grater` filter gets its connection closed.
- The `ADD_ONION` rules accept only two key types, so a profile with an old key type needs a new rule.
- The `uwt` wrappers for curl and dnf exit with an error when the Tor proxy does not answer. Setting `UWT_ALLOW_NO_STREAM_ISOLATION=1` brings back the old behavior.
- `anon-auth-autogen` on Qubes exits with an error until `ip=` is set.
- `wipe-ram.sh` waits five seconds and warns at shutdown when `init_on_free=1` is missing.

None of the patches carries a `Signed-off-by`, so a person has to review them first.

## Not checked

All checks ran on one Linux host, not on Qubes or in a Whonix, Kicksecure or Mirage qube. No unit ran under systemd, no AppArmor profile was loaded, no package was built and no PAM stack ran. No unikernel was built or booted and no Xen hypercall ran, so `mirage-xen` and `mirage-qubes` behavior is stood in for. DKMS did not run for `tirdad`.

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, Whonix repositories | Gemini 4 Neon |
| Discovery, Kicksecure and MirageOS repositories | Gemini 4 Carbon |
| Cross-family review of the Whonix bundle | Gemini 4 Carbon |
| Cross-family review of the Kicksecure and MirageOS bundle | Gemini 4 Neon |
| Patches, harnesses and this report | Claude Sonnet 5.5 |
| Cross-family review of this report | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote it, Neon reviewed it, no hand check.
