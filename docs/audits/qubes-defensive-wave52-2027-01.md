# Wave 52: Xen, stubdomain, kernel build, TPM migration, Whonix, Kicksecure and Mirage firewall fixes

This wave published 14 verified commits in 9 repositories, in two proof bundles. Bundle 1 holds 6 commits in 4 `QubesOS/*` repositories, and Bundle 2 holds 8 commits in 5 Whonix, Kicksecure and Mirage repositories. Thirteen commits are fixes and one is a test.

No Qubes Security Bulletin follows from this wave. All 14 commits are reliability or hardening changes, and none is presented as a security fix. Nothing ran on a Qubes OS system, so no impact on a real installation is claimed either way.

## Bundle 1: Xen, the stubdomain, the kernel build and the TPM migration

| Repository | Commits | Fixes |
|---|---|---|
| `QubesOS/qubes-vmm-xen` | 1 | On an AMD CPU, or an Intel CPU without HWP, Xen started with no cpufreq driver at all. The patch counts both driver entries, so the `xen` driver is tried after HWP. |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | 3 | A `LD_LIBRARY_PATH` that ends in a colon made `rootfs/gen` delete the whole staged root file system, so it now skips empty entries. `rootfs/init` waited for PulseAudio forever when it was missing or had exited, so QEMU never started. It now gives up after 6000 tries and ends with an error. A failed host ROM read dropped a reference nobody took on the passed-through device, so the ROM region is now unparented. |
| `QubesOS/qubes-linux-kernel` | 1 | When the newest Fedora release ends in 0, such as 50, both scripts still picked 49. They now match `f[1-9][0-9]`. |
| `QubesOS/qubes-trousers-changer` | 1 | A migration that stopped after the identify step left the TPM state in `/var/lib/tpm.migrating`, and `tcsd` started empty. The migration now resumes the move when the leftover directory exists. |

Proof bundle: [qubes-defensive-xen-stubdom-kernel-tpm-20270101](../../proofs/qubes-defensive-xen-stubdom-kernel-tpm-20270101/README.md), also as a [folder at commit 7233310](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/7233310911852233187fdc521880c66d78d264fe/proofs/qubes-defensive-xen-stubdom-kernel-tpm-20270101). It holds 6 fixes and no test commit, and its checks live in the bundle.

One change reaches more than a script. Xen now tries the `xen` cpufreq driver on machines where it found none, which changes power management on AMD and non-HWP Intel hosts. The bundle ran no such host.

## Bundle 2: onion-grater, Whonix firewall, Qubes-Whonix, security-misc and the Mirage firewall

| Repository | Commits | Fixes |
|---|---|---|
| `Whonix/onion-grater` | 3 | After Tor restarted, the session opened a new control connection and never closed the old one. When the client went away, the handler closed only its first controller, so the new connection, its two `stem` threads and any onion service added on it stayed open until `onion-grater` was restarted. The session now closes the controller it replaces, and the handler closes the session's current controller. Tor events and replies wrote to one socket without a lock, so an event could land between the lines of an answer. Each write now holds a per-session lock. A request line that did not parse as a command got no reply and left the client waiting. It now gets the `510 Command filtered` reply. |
| `Whonix/whonix-firewall` | 2 | `enable-firewall` created two failure marker files and nothing removed them, so a fixed firewall still looked failed until the next boot. It now removes both after a good load. A second commit adds the test. |
| `Whonix/qubes-whonix` | 1 | A missing `/qubes-netvm-gateway` key ended `network-proxy-setup` before its own check, and an empty IPv6 gateway key became the address `/128`. Tor then could not bind to `eth1`. Both reads now tolerate a missing key, and `/128` is added only to a non-empty address. |
| `Kicksecure/security-misc` | 1 | `remount-secure` judged a folder by every mount stacked on it, so a hardened mount underneath hid an unhardened one on top. It now uses the mount in effect. |
| `mirage/qubes-mirage-firewall` | 1 | `My_dns.send_recv` reserved a UDP port and a reply waiter and released them with a map that does not run on cancellation. Each client that disconnected during a `dsthost=` lookup leaked one of each. The release now runs in `Lwt.finalize`. |

Proof bundle: [qubes-defensive-whonix-kicksecure-mirage-20270101](../../proofs/qubes-defensive-whonix-kicksecure-mirage-20270101/README.md), also as a [folder at commit ceae2cd](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/ceae2cdb3bcd8d9d7cef65e982c7a75b92965718/proofs/qubes-defensive-whonix-kicksecure-mirage-20270101). It holds 8 commits: 7 fixes and 1 test commit. The `onion-grater` project keeps its tests in a separate repository, so the tests of that series are in the bundle.

## What was left out

The audit behind Bundle 2 reported 15 items, and the bundle dropped those that earlier waves already cover, those that are wrong, and those that need a decision first.

| Group | Why no commit |
|---|---|
| Onion service events, control character patterns, per-client onion isolation, IPv6 firewall rules, the lockdown transaction, NAT port randomness and `replace-ips` address boundaries | Earlier submissions already cover them. |
| The claim that any local user can force a power-off with a forged uevent | Wrong. A test as the user `nobody` got a permission error, and only a process with network administration rights can send it. |
| The `emerg-shutdown` FIFO hang-up | Only root can cause it. |
| Systemd and AppArmor changes for two Whonix services | They cannot be checked without running the services. |
| Connection-tracking flush, reload path, remote-support listener, updates-proxy ordering, `apt` matching, IPv6 prefixes in `replace-ips` | Each needs a design decision or a real Whonix system. |
| `fm-shim` symlink swap, USBGuard group, `permission-hardener` directory mode | Out of scope in the project's own notes, or a configuration choice. |
| Mirage uplink restart deadlock, slow DNS client loop, fragment and frame-size handling, ARP answer for every address | Each needs a Qubes system to test, and a release note calls the ARP answer intended. |

## Verification

Each bundle has a `verify.sh` that rebuilds every patched tree from the patches on clean clones and compares the commits and trees with the recorded hashes. Each fix check must fail on the base tree, pass on the patched tree and fail again with the fix reverted. Both logs end with `ALL CHECKS PASSED`.

| Run | Check | Result |
|---|---|---|
| Bundle 1 | Scenario scripts for each of the 6 fixes. The changed Xen patch is applied to Xen 4.22.1 and the changed QEMU patch to QEMU 11.1.3. | The red scenarios fail on the base and with the fix reverted, and pass with the fix. Both patches apply without fuzz. `bash -n` and `sh -n` pass, and ShellCheck reports no new message. |
| Bundle 2 | Each fix has a test on copies of the changed scripts, with stand-ins for `nft`, `mount`, `findmnt`, `ifconfig`, `ip` and `qubesdb-read`. The real `my_dns.ml` is compiled against stand-in modules. | All 7 fixes pass the three arms. Tests of unchanged behavior pass on the base and the patched tree. The 7 `onion-grater` tests pass, and ShellCheck reports 0 findings on the base and the patched tree. |
| Commits | Author, committer and dates of every commit. | Author and committer are the same, the dates are equal, no trailers are present, and `git diff --check` reports nothing. |
| Review | A reviewer from another model family read both bundles. | Both bundles passed. |

The decisive lines of Bundle 1:

```text
PASS: qubes-vmm-xen: 'Fall back to the xen cpufreq driver without HWP' (cpufreq): the red scenarios fail on the base, the others pass
PASS: qubes-vmm-xen: 'Fall back to the xen cpufreq driver without HWP' (cpufreq): the red scenarios fail with the fix reverted
PASS: qubes-vmm-xen: the whole patch queue applies to Xen 4.22.1 without fuzz
```

## What was not tested

Nothing ran on Qubes OS or Whonix, and no package was built. The harnesses ran on plain Linux, and no step used a real Tor, `nftables` ruleset, QubesDB, mount, TPM or dom0.

Bundle 1 only applied the Xen and QEMU patches to the release tarballs. It did not build or boot them, so the cpufreq, PulseAudio and ROM fixes have no hardware run behind them.

Bundle 2 did not build the Mirage firewall. Only `my_dns.ml` was compiled, against stand-ins, so the result is not a unikernel test, and `ocamlformat` did not run. The firewall test calls a safe delete tool that `verify.sh` replaces with plain `rm`.

## Result

No exploit was run against Qubes OS, and no Qubes OS security impact is confirmed. The 13 fixes are reliability or hardening changes, and the other commit is a test. The fixes were tested only in harnesses.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding for Bundle 1 | Gemini 4 Neon |
| Bug finding for Bundle 2 | Gemini 4 Carbon |
| Patches, tests, harnesses and bundle texts | Claude Sonnet 5.5 for both bundles |
| Review of both bundles | Gemini 4 Neon |
| This report | Claude Sonnet 5.5 |
| Review of this report | Gemini 4 Neon |
| Provider fallbacks | Transient 502 errors triggered fallback attempts that all failed with zero tokens: to Claude Sonnet 5.5 and 5.6 routes while writing the fixes, and to Gemini 4 Carbon and GPT 6.3 Astra while reviewing this report. Every completed turn ran on the model named in its row above, so GPT 6.3 Astra and Claude Sonnet 5.6 completed no turn. |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the bugs, Claude Sonnet 5.5 wrote the fixes and texts, and Gemini 4 Neon reviewed them, without hand checks.
