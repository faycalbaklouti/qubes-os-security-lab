# Wave 44: Kicksecure packages, MirageOS libraries and SecureDrop Workstation

This wave audited 22 repositories of Kicksecure, MirageOS and SecureDrop Workstation for Qubes OS 4.3.2. It found no break of Qubes OS core, and it published 31 tracker-only commits (28 fixes and 3 test commits) in two verified proof bundles. We submitted nothing upstream.

The Kicksecure fixes cover the `browser-choice` launcher, the sudo rule of the live-ISO installer wrapper, the swap file handling, an AppArmor profile and the shared AppArmor base abstraction. The MirageOS fixes cover the Xen receive ring, the ARP and restart handling of the VPN unikernel, and the GUI, qrexec and QubesDB code of the Qubes library. The SecureDrop fixes cover reply deletion, the onion service origin and the MIME types of the devices qube.

## Scope

Two audit tracks read the code and checked each finding against the code, the tools it runs with and generated data.

| Audit track | Repositories audited | Findings reported | Repositories with commits |
|---|---|---|---|
| Kicksecure boot clock, swap, AppArmor, live ISO and setup wizard | 14 | 7 | `browser-choice`, `bootclockrandomization`, `live-config-dist`, `rads`, `swap-file-creator`, `apparmor-profile-dist` |
| MirageOS Xen and Qubes libraries and SecureDrop Workstation | 8 | 12 | `mirage-net-xen`, `qubes-miragevpn`, `mirage-qubes`, `securedrop-client`, `securedrop-workstation` |

Eleven repositories have no commit. Eight Kicksecure repositories had nothing the audit could confirm. Three SecureDrop repositories are archived, and their code now lives in `securedrop-client`.

None of the findings meets the bar for a Qubes OS security bulletin. The Kicksecure and SecureDrop packages are not Qubes OS core, and the MirageOS libraries are community unikernels. A repository without a commit is not proven clean. It only means the audit found nothing that this wave could fix with a test.

## Bundle 1: browser-choice, live-config-dist, swap-file-creator and three more

| Repository | Commits | Fixes |
|---|---|---|
| `Kicksecure/browser-choice` | 5 | A URL goes to the launch script as a quoted parameter (`"$1"`) instead of being joined into the `bash -c` command, so `;`, `$(...)` and `&` in it do not run or cut anything. An argument that starts with a dash is not passed on. Settings of a plugin repo are cleared after each `[repo:...]` section. `tab_changed()` no longer raises an `AssertionError`. The privleap action `chromium-deb-update-install` drops `pkexec`, and the log names the script that runs. |
| `Kicksecure/bootclockrandomization` | 1 | The AppArmor profile allows reading `/run/qubes/this-is-templatevm`. |
| `Kicksecure/live-config-dist` | 2 | The sudo rule of the Calamares wrapper has no `SETENV` tag, and the wrapper uses a fixed search path. |
| `Kicksecure/rads` | 1 | The comment names the shipped unit `rads-block-display-manger`, so masking it works. |
| `Kicksecure/swap-file-creator` | 2 | A symlinked swap file is turned off by its canonical path. The free-space check counts a link as 0 bytes. |
| `Kicksecure/apparmor-profile-dist` | 2 | Profiles may only read `/var/lib/dbus/machine-id`, and the faillock rule matches `*` instead of `**`. |

Proof bundle: [qubes-defensive-kicksecure-browserchoice-apparmor-swap-20261231](../../proofs/qubes-defensive-kicksecure-browserchoice-apparmor-swap-20261231/README.md), also as a [folder at commit e73bad7](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/e73bad71126168c568e1921b23e53d723ecfe344/proofs/qubes-defensive-kicksecure-browserchoice-apparmor-swap-20261231). It holds 13 fix commits in 6 repositories, the patches, the harnesses and the verification log. `trees.json` lists 14 repositories, and 8 of them have no commit.

Two fixes close a way to run commands. In the harness, a URL with `;id` ran `id` before the fix. On a live ISO, any user of the `sudo` group could pick the environment of the root process that starts Calamares. Some fixes change behaviour. `browser-choice` drops an argument that starts with a dash and starts no browser. Calamares no longer gets variables such as `XDG_RUNTIME_DIR` from the caller. A confined `dbus-launch` can no longer create a missing `/var/lib/dbus/machine-id`. On Debian the file exists, so no effect is expected, but it was not run. The unit that `rads` ships keeps its misspelled name, so existing masks keep working.

## Bundle 2: mirage-net-xen, qubes-miragevpn, mirage-qubes and SecureDrop

| Repository | Commits | Fixes |
|---|---|---|
| `mirage/mirage-net-xen` | 3 | The receive status is read as signed, so an error response is no longer a 65535 byte packet. A response that runs past its 4096 byte page is an error and releases the grant. An MTU outside 68 to 9000 in the frontend directory falls back to 1500. |
| `robur-coop/qubes-miragevpn` | 3 | The ARP responder answers for the gateway address, not the address of the client. An empty `/qubes-secondary-dns` uses the primary resolver. A restarted client takes over its address and no longer blocks the removal loop. |
| `mirage/mirage-qubes` | 6 | Two GUI messages write their fields in wire order, and a long window title is cut. An empty `Client_flow.write` sends no stdin EOF, and the vchan of an outgoing qrexec call is closed. QubesDB keeps committed rules when a prefix is removed before the next commit, and it refuses a 64 character path. |
| `freedomofpress/securedrop-client` | 5 (3 fixes, 2 tests) | Deleting a reply that is not synced cancels it, instead of leaving it queued. The onion service origin loses its trailing slash. `sd-devices` opens `.doc`, rar, djvu, avif, heic and heif files in a disposable qube. One test covers the origin and one covers the reply deletion. |
| `freedomofpress/securedrop-workstation` | 1 (test) | The test fixture expects the six added MIME types. |

Proof bundle: [qubes-defensive-mirage-xen-qubes-securedrop-20261231](../../proofs/qubes-defensive-mirage-xen-qubes-securedrop-20261231/README.md), also as a [folder at commit c5c0e92](https://github.com/faycalbaklouti/qubes-os-security-lab/tree/c5c0e9243c0b065999025f82a1238b145a827479/proofs/qubes-defensive-mirage-xen-qubes-securedrop-20261231). It holds 18 commits (15 fixes and 3 test commits) in 5 repositories, the patches, the harnesses and the verification log. `trees.json` lists 8 repositories, and the three archived ones have no commit.

The ARP change alters what a client sees when it probes its own address. The `securedrop-client` change moves six file types to a disposable qube. A backend with an out of range MTU now gets 1500 instead of that value.

## Verification

Each bundle has a `verify.sh` that applies the series to clean clones and compares every commit and tree with the recorded hashes. It then runs each check on the base tree, where the expected ones must fail, and on the patched tree, where all must pass. Both logs end with `ALL CHECKS PASSED`.

| Bundle | Check | Result |
|---|---|---|
| 1 | `browser-choice` runs with PyQt5 5.15 on the offscreen platform and real `bash`, and a fake browser records its arguments. `sudo` 1.9 runs the sudoers file of the patch in a mount namespace with a test user and a `calamares` that prints its environment. `apparmor_parser -Q` 4.0 compiles the profiles, and the checks read the compiled rules. The swap script runs with stand-ins for `swapon`, `swapoff` and `df`. | The checks in `expected-base-failures.txt` fail on the base commits and pass with the fixes. The `;id` URL ran `id` before the fix and not after it. |
| 2 | OCaml harnesses build the unmodified source files against stand-ins for Xen, vchan and the Mirage network stack. A TypeScript harness runs the database module of `securedrop-client` under bun with `bun:sqlite`, and a Python check runs `configure_onion_service.py` and reads the MIME files. | The checks fail on the base trees and pass on the patched trees. The proxy test added to `securedrop-client` fails without the fix. |

Nothing ran on a Qubes OS system, in a Kicksecure or Whonix 18 qube, on a live ISO or in a booted unikernel. The path from another qube through `qubes.OpenURL` into `browser-choice` was not run. No AppArmor profile was loaded into a kernel, and no `swapon`, btrfs file system or `systemd` boot was used. Two source files of the unikernels do not build here. The new `datastore.test.ts` test needs the `node_modules` of the Electron project. No package was built or installed.

## Observations without a patch

| Repository | Left unpatched | Why |
|---|---|---|
| `apparmor-profile-dist` | The `/run/faillock` rule stays in the shared abstraction. | Its comment says `sudo` needs it inside confined programs, and those profiles are in other repositories that were not tested. The patch narrows the glob only. |
| `mirage-net-xen` | Descriptor accounting for aggregated receive frames, and a backend shutdown that waits for a frontend that never closes. | Not part of this series. |
| `qubes-miragevpn` | A client that stalls its handshake still blocks the others, and NAT state is not flushed when a client leaves. The uplink IPv6 stack, the ignored firewall rules, the DNS redirect for all ports and NAT source port 0. | The last four need a design decision. |
| `mirage-qubes` | The notification service leaks its vchan on a version error, a QubesDB read does not see a local write, and the GUI protocol version is too old for the clipboard length field. | Not part of this series. |
| `securedrop-client` | The switch that disables Tor and the `Host` header in the proxy, the `udisksctl` output pattern in the export code, and 81 LibreOffice types. | The MIME list needs a decision on removing the viewers or listing every type. |

## Result

No exploit was run against Qubes OS and no security impact is claimed. The two tracks found no break of Qubes OS core, and each commit is a functional or hardening fix, or a test for one.

Three findings sit on cross-qube or cross-domain interfaces of third-party packages: the launcher of Kicksecure, the Xen network library of MirageOS and the devices qube of SecureDrop. They were tested only in local harnesses, and none ran on a Qubes OS system.

In the harnesses, a URL with a shell command ran it through `browser-choice`, and a user of the `sudo` group could set the environment of a root process. The `mirage-net-xen` harness showed `RX.Response.read` decoding an error status as a 65535 byte packet and accepting a response past the 4096 byte page. The resulting grant and page leak in `netif.ml` comes from reading the source, because that file does not build here. A deleted reply that was not yet synced stayed queued.

<details>
<summary>Models used</summary>

| Step | Models |
|---|---|
| Bug finding in the Kicksecure repositories | Gemini 4 Neon |
| Bug finding in the MirageOS and SecureDrop repositories | Gemini 4 Carbon |
| Patches, tests, harnesses, bundle texts and this report | Claude Sonnet 5.5 |
| Review of Bundle 1, two rounds | Gemini 4 Neon |
| Review of Bundle 2, two rounds | Gemini 4 Neon |
| Review of this report, two rounds | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Gemini 4 Carbon found the bugs, Claude Sonnet 5.5 wrote the patches and this report, and Gemini 4 Neon reviewed them, with no hand checks.
