# Early boot, network setup and qmemman fixes

Six small fixes in three repositories. A qube with its own MAC address works behind a NAT. A hosts file with a single `localhost` per line keeps it. A qube without a D-Bus daemon still gets its name servers. A PCI device that fails to hide stops the dom0 boot. A removed kernel no longer leaves a dead `default=` in `xen.cfg`. A qube with a low `maxmem` gets a memory target within it. Fixes and tests are in separate commits. The harnesses run the real code of the patched files. They fail on the base commits and pass with the patches.

## What the patches change

| Repository | What breaks | Fix |
|---|---|---|
| `qubes-core-agent-linux` | A qube that has its own `mac` property and a visible IP address different from its real one gets an ARP filter and a neighbour entry for the default MAC address. The net qube drops all its traffic. | `vif-route-qubes` reads the MAC address from Xenstore before the NAT setup and `vif-qubes-nat.sh` uses it. The code that read it later is gone. |
| `qubes-core-agent-linux` | On a hosts file with one name per line, as in Arch based templates, the host name replaced `localhost` on the `127.0.0.1` and `::1` lines. | A lone `localhost` gets the qube name after it. Lines with several names behave as before. |
| `qubes-core-agent-linux` | `qubes-setup-dnat-to-ns` ends with an exception when the system bus socket does not exist, as in a qube without D-Bus. `setup-ip` stops with it. | A missing socket is handled like no reply from D-Bus. The script reads `resolv.conf`. |
| `qubes-core-admin-linux` | The loop that hides PCI devices from dom0 runs in a subshell on the left side of `\|\|`. The shell ignores `set -e` there. A failed unbind or bind of any device except the last goes unnoticed. dom0 boots with that network or USB controller still in use by its own drivers. | The three writes check their result. Every failure stops the boot on Xen, as it already did for the last device. |
| `qubes-core-admin-linux` | Removing a kernel deletes its section in `xen.cfg` but keeps `default=` pointing at it. This happens when the newest kernel is removed before it was booted, for example to go back to the previous one. `xen.efi` has no entry to boot. | `default=` moves to the newest remaining entry. |
| `qubes-core-admin` | `pref_mem()` limits the target to `maxmem` and then raises it to 200 MiB. A qube with a `maxmem` below 200 MiB gets a target above its own limit. | The minimum comes first and the `maxmem` limit last. |

## Checks

| Check | Code it runs | Before | After |
|---|---|---|---|
| unit test `test_012_pref_mem_domU_low_maxmem` | the real `pref_mem()` | the target is 200 MiB for a 100 MiB qube | the target is 100 MiB |
| `vif_nat_peer_mac.py` | the real `vif-route-qubes` and `vif-qubes-nat.sh`, with stand-ins for `ip`, `nft`, `conntrack`, `xenstore-read` and `qubesdb-read` | the veth pair, the ARP filter and the neighbour entry use `00:16:3e:5e:6c:00` | all three use the MAC address of the qube |
| `early_vm_config_hosts.py` | the real `qubes-early-vm-config.sh` on a two column, a Fedora and a Debian hosts file, run twice each | `localhost` is gone from the two column file | `localhost work` on the two column file, and the other two files come out as before |
| `dnat_without_dbus.py` | `get_dns_resolved()` of the real script with the real `dbus` module and a bus address that does not exist | `DBusException` with `FileNotFound` | the name servers of `resolv.conf` |
| `pciback_fail_open.py` | the real `qubes-pciback.sh` with two devices, a scratch directory for `/sys` and stand-ins for the dracut helpers. The first device cannot be unbound | exit code 0 and the second device is bound, so the script reports success | `Cannot unbind PCI devices.` and nothing is bound |
| `efi_default_removed.py` | the real `kernel-xen-efi.install` adding and removing a kernel in a scratch directory | `default=` names the removed kernel | `default=` names the kernel that was there before |

After the fixes, the 8 tests of the qmemman module pass and `bash -n` or `sh -n` passes on the five shell scripts. The script `qubes-setup-dnat-to-ns` parses. The shellcheck result of the touched files has no new message.

## Earlier work and overlap

No patch here repeats an open or merged item. These open pull requests are close to them:

| Pull request | Relation |
|---|---|
| QubesOS/qubes-core-admin#1006 | It changes how qmemman balances surplus memory in `systemstate.py` and `qmemmand.py`. These patches change `pref_mem()` only. Both add tests to `qubes/tests/qmemman.py`, so one needs a rebase after the other. |
| QubesOS/qubes-core-admin-linux#251 | It makes `qubes-pciback.sh` honour repeated `rd.qubes.hide_pci` options. It edits how the options are read. The fix here edits the hiding loop. The two may need a rebase. |
| QubesOS/qubes-core-agent-linux#711 | It deletes DNS conntrack entries at the end of `qubes-setup-dnat-to-ns`. The fix here edits the D-Bus error handling at the top of the same script. |
| QubesOS/qubes-core-agent-linux#705, QubesOS/qubes-core-agent-linux#709 and QubesOS/qubes-core-agent-linux#710 | They change the nft rule files, `qubes-nmhook`, `mount-dirs.sh` and `qubes-iptables`. None of them edits a file that these patches change. |

Earlier bundles already fixed `save_mem()` with a string domain ID and the read past the buffer in `meminfo-writer`. They are not repeated.

## Findings not patched

I left these out because the fix changes behaviour that only a live Qubes OS test can judge, or because it needs a design decision from the maintainers. I did not check these claims again here.

| Area | Left out |
|---|---|
| qmemman | The guest can keep a balloon stuck by reporting alternating small `meminfo` values. The fallback in `do_balance()` can lower the target of a needy domain. `inhibit_balloon_up()` can never trigger, because it compares against a value that is at least its own limit. The request handler does not refresh a domain list that went stale. |
| `maxmem` | A running qube that changes `maxmem` to 0 keeps its old `hotplug-max`. There is no handler for resetting `maxmem`, so `qvm-prefs --default` skips the check for a running qube. |
| `qubes-setup-dnat-to-ns` | With a VPN and an uplink that both set DNS, the first and second name servers can come from the wrong links. The `dnat-dns` chain has no interface group. The hooks ignore `disable-dns-server`. |
| `meminfo-writer` and `qrexec-agent` | The agent wakes the writer once, and only for a process ID up to 65535. The writer blocks `SIGUSR1` after the fork. |
| `vif-route-qubes` | The accelerated flow table is built before the NAT setup moves the interface. A qube with only a fake gateway gets no NAT. |
| `qubes-early-vm-config.sh` | The checks of protected files name `/etc/hostname` and `/etc/timezone` for `/etc/hosts` and `/etc/localtime`. The service has no ordering against `qubes-bind-dirs.service`. |
| Kernel and boot files | `qubes-prepare-vm-kernel` writes neither `default-kernelopts-common.txt` nor `memory-hotplug-supported`. The libvirt template joins two option strings without a space. The 1 GiB volatile disk check of the initramfs scripts is one megabyte short. |

## Limits of the evidence

I ran unit tests and the harnesses on a Linux build host. I did not test on a live Qubes OS system, with a real NAT qube, a real dom0 boot or a real `xen.efi` entry. The harnesses use stand-ins for the tools that need Xen, the network or the firmware.

The PCI fix changes one behaviour on purpose. A failure to hide any listed device now stops the boot on Xen, where only the last device did before. A kernel command line that lists a device twice may now fail on an earlier entry. Outside Xen it is still a warning.

The hosts fix leaves the replacement of the last alias on lines with several names as it was. A Debian `::1` line still loses `ip6-loopback`.

The core-agent-linux patches change 30 non-test lines. Twelve of them move the MAC address check of `vif-route-qubes` above the NAT setup, so the NAT script can use it.

## Files

- `patches/<repository>/` has the commits as `git format-patch` output. Fixes and tests are in separate commits where the repository has tests for the code. The two other repositories have no fixture for shell scripts, so their checks are the harnesses.
- `harnesses/` has the five harnesses above.
- `trees.json` has the base commit, the final commit and tree, and every commit of each repository.
- `verify.sh` applies the patches with `git am`, compares the trees and runs every check. `verification.log` is its output.
- `style-check.log` lists the checks of every commit message and of every patch series, and of this page.

Run it with `REPOS_SEARCH_PATH=/path/one:/path/two ./verify.sh`. `VERIFY_TMP` names the directory for scratch files. It needs git, bash, tar, and Python with pytest, lxml, jinja2 and dbus. The checkouts are the three patched repositories and `qubes-core-qrexec`.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery of the problems | Gemini 4 Carbon |
| Patches, tests, harnesses and this page | Claude Sonnet 5.5 |
| Cross-family review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon found the problems, Claude Sonnet 5.5 wrote the patches, tests and page, Gemini 4 Neon reviewed them, nothing by hand.
