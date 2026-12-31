# Audit update 31 December 2026: Wave 27, stubdomain, PCI, firewall and vchan

Wave 27 found no Qubes security bulletin. It adds 14 defensive commits in 6 `QubesOS/*` repositories, split into two tracker-only bundles: 9 minimal fixes and 5 separate unit-test commits. We opened no upstream pull request or ticket, and no patch ran on a Qubes OS system. The [model list](#models-used) names every model.

The worst bug is in `qubes-core-admin`. `xl pci-list` prints the virtual slot of a device in hexadecimal, but the detach code matched decimal digits only. For a device in slot `0a` or above, the code logged "already detached" and returned without detaching it.

| Bundle | Repositories | Commits | Commit |
|---|---:|---:|---|
| [qubes-defensive-stubdom-pci-hexslot-vchan-20261230](../../proofs/qubes-defensive-stubdom-pci-hexslot-vchan-20261230) | 3 | 6 | `58ec5b237def` |
| [qubes-defensive-firewall-dns-inputproxy-winvchan-20261231](../../proofs/qubes-defensive-firewall-dns-inputproxy-winvchan-20261231) | 4 | 8 | `ff7111c3670e` |

`qubes-core-admin` appears in both bundles with 4 commits each, so the 14 commits touch 6 unique repositories.

## Why nothing went to qubes-issues

New upstream submissions are paused, so every commit stays in our tracker. None of the bugs meets the bar for `QubesOS/qubes-issues`, which only gets verified security impact on a default Qubes OS install.

- **PCI detach and attach lookup** only matter for dynamic PCI hot-detach and for devices behind a bridge. An administrator has to attach a PCI device in the first place, and the failure is a wrong state in dom0, not access across qubes.
- **The two C hardening fixes** need a failed `read()` or a failed notification. The stub domain proxy exits, or QEMU in the stub domain spins. Both need a stub domain or a peer that already misbehaves, and the damage stays in that qube.
- **Firewall rules** need the administrator or the owner of a qube to save a rule such as `1.2.3.4/08` or `proto=icmp specialtarget=dns`. Such a rule already made the net qube drop all traffic, so the fix removes a self-inflicted outage and crosses no boundary.
- **The input proxy** frees a pointer into `argv`. The command line comes from the person who starts the receiver, not from another qube.
- **The Windows vchan write** sends one stale byte when the peer notification fails. That needs a Windows qube with a broken event channel, which is an opt-in tool.

## Bundle 1: Stubdomain and PCI

Three repositories with 6 commits: 2 fixes and 2 tests in `qubes-core-admin`, plus one fix each in the stub domain proxy and the GUI agent.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-admin` | The detach code matched decimal digits in the output of `xl pci-list`, so a device in a virtual slot such as `0a` was never detached. `attached_devices()` also cut the segment off the address that xen-pciback reports. A device behind a bridge has a longer path from `sbdf_to_path()`, so the two never matched and the device was listed as attached nowhere. | Match hexadecimal digits in the slot and the function. Key the map with `sbdf_to_path()`, as `PCIDevice` does. Each fix has its own test commit. | 4 |
| `QubesOS/qubes-vmm-xen-stubdom-linux` | When `read()` on the UNIX socket failed with `EAGAIN`, `vchan-socket-proxy` still added the returned `-1` to the buffered byte count. The next vchan write used a negative size and the proxy exited. | Count the bytes only when `read()` returned some. | 1 |
| `QubesOS/qubes-gui-agent-xen-hvm-stubdom` | The loop that discards a message the agent does not handle subtracted the result of `libvchan_read()` from the bytes left. After a failed read the number grew and the loop never ended, so QEMU in the stub domain spun. | Stop at a read that returns 0 or less and wait for the next event. | 1 |

The commits in `qubes-core-admin` are one series of two fix and test pairs. Nothing is shared with the other two repositories, so the three parts could go out separately.

| Check | Without the commits | With the commits |
|---|---|---|
| `test_023_pre_detach_pci_hex_slot` | the detach service is not called | the service is called |
| `test_024_attached_devices_behind_bridge` | the key is `c6_00.0` instead of the path | the key is the path |
| Proxy harness | the proxy exits with status 1 and nothing reaches the vchan | `HELLO` reaches the vchan and the proxy keeps running |
| GUI agent harness | `FAIL: the loop did not stop after 1000 reads` | all four cases pass |

The two C repositories have no unit tests, so each has a harness instead. The proxy harness builds the real `helpers/vchan-socket-proxy.c` with `-Wall -Wextra -Werror`, AddressSanitizer and UBSan against a small stand-in for libxenvchan. The GUI agent harness cuts the discard block out of the real `qubes-gui.c`, because that file needs the QEMU tree, and builds it the same way.

## Bundle 2: Firewall, DNS, input proxy and Windows vchan

Four repositories with 8 commits: 5 fixes and 3 tests.

| Repository | What breaks | Fix | Commits |
|---|---|---|---:|
| `QubesOS/qubes-core-admin` | `qubesd` accepts a network such as `1.2.3.4/08` and keeps the leading zero. `nft` rejects it, so the net qube cannot load its firewall. It also accepts `proto=icmp specialtarget=dns`, which the net qube turns into `icmp dport 53`, and `nft` rejects that too. | Store the parsed prefix length instead of the typed text. Refuse `specialtarget=dns` with other protocols when the rule is created, and reset the target when `on_set_proto` changes the protocol. Each fix has its own test commit. | 4 |
| `QubesOS/qubes-core-agent-linux` | A `specialtarget=dns` rule with a port range around 53, such as `1-1024`, is skipped when the `nft` rules are built. A drop rule has no effect, although `is_blocked()` treats the traffic as blocked. | Match the DNS servers on port 53 when the range includes it, with a test. | 2 |
| `QubesOS/qubes-app-linux-input-proxy` | `input-proxy-receiver` stores the `--name` argument as a pointer into `argv` and calls `free()` on it at exit. | Copy the argument with `strdup()`. | 1 |
| `QubesOS/qubes-vmm-xen-windows-pvdrivers` | When the notification of the peer fails, `libxenvchan_write()` adds `-1` to the buffer position. The next pass sends the byte in front of the buffer and the call reports success. | Return `-1` as soon as `do_send()` fails. | 1 |

| Harness or test | Code it runs | Before | After |
|---|---|---|---|
| Firewall rule to `nft` | `qubes.firewall.Rule` from `qubes-core-admin`, then `prepare_rules()` from `qubes-core-agent-linux`, then `nft -c` | two rules fail in `nft`, and the DNS drop rule is missing | `qubesd` refuses the first rule, and `nft` accepts the other two with the drop rule in place |
| Input proxy name | the real `input-proxy-receiver.c`, built with ASan, run with `--name` | ASan reports a `free()` of memory that `malloc()` never returned | no report |
| Windows vchan write | the real `libxenvchan/io.c`, built on Linux with stand-ins for the Windows headers and a failing notification | the call returns 16 and reports success | the call returns -1 |

A firewall rule saved earlier with that protocol and target is now refused when `qubesd` loads the firewall of the qube. Such a rule already made the net qube drop all traffic.

## Defensive commits

| Repository | Bundle | Base commit | Final tree | Fixes | Tests |
|---|---|---|---|---:|---:|
| `qubes-core-admin` | 1 | `8e45f31d198d` | `a7f8575d0947` | 2 | 2 |
| `qubes-vmm-xen-stubdom-linux` | 1 | `33cfacfd50a1` | `f9bbdc52c4d9` | 1 | 0 |
| `qubes-gui-agent-xen-hvm-stubdom` | 1 | `9c7c0302c40b` | `670d1f545898` | 1 | 0 |
| `qubes-core-admin` | 2 | `8e45f31d198d` | `130bc16e9d8a` | 2 | 2 |
| `qubes-core-agent-linux` | 2 | `b7b82087aaf3` | `f7fdfde04591` | 1 | 1 |
| `qubes-app-linux-input-proxy` | 2 | `7d6ceb87f1b2` | `35ce92f8aa5e` | 1 | 0 |
| `qubes-vmm-xen-windows-pvdrivers` | 2 | `b3a10ee8e659` | `7b556628690d` | 1 | 0 |

The totals are 9 fixes and 5 tests. The two `qubes-core-admin` series start from the same base commit and touch different files, so they apply together.

## Left out on purpose

| Topic | Why it has no commit here |
|---|---|
| The dom0 copy of `vchan-socket-proxy` in `qubes-vmm-xen` | It is a patch file of the Xen series, so a fix is a patch on top of a patch. The Xen packager has to decide. |
| `start_qrexec_daemon(stubdom=True)` and the `qrexec` feature of the guest | Waiting for the stub domain agent turns a start that works today into a failure when that agent is late. That is a behavior change for the maintainers. |
| Several PCI segments in the QEMU device id | The test data has no second segment, so it cannot be proven here. |
| Port ranges and conntrack in the net qube firewall | `QubesOS/qubes-core-agent-linux#704` already covers it. The skipped DNS rule is a different place. |
| DNS rules with a protocol in the Mirage firewall | `mirage/qubes-mirage-firewall#238` and `#242` cover that implementation. |
| Input proxy keyboard codes and the reverse channel of `input-proxy-sender` | `QubesOS/qubes-app-linux-input-proxy#45` covers key codes, and the reverse channel needs a design decision. |
| Linux `libxenvchan` crash on failed server setup | `QubesOS/qubes-vmm-xen#224` covers it. |
| Windows qrexec handle limits and Windows QubesDB retry gaps | They need a Windows build and a test in a Windows qube. |
| Split GPG 2 inquiries split over two `D` lines | The fix reassembles data in security-sensitive parsing code, so it is left for the maintainers. |

`QubesOS/qubes-core-admin#1047` speeds up device listings and may touch the same area of `qubes/ext/pci.py`, so one side would need a rebase.

## Not checked

All checks ran on one Linux host, not on Qubes OS. The core-admin tests use the sysfs data that the repository already ships. The Windows harness compiles the real `io.c` on Linux. It uses small stand-ins for the Windows types and the Xen control library. It shows the control flow of `libxenvchan_write()`, not a run inside a Windows qube. The input proxy and the two stub domain C repositories have a harness and no test commit.

<details id="models-used">
<summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery, stubdomain and PCI bundle | Gemini 4 Neon |
| Discovery, firewall, input proxy and Windows vchan bundle | Gemini 4 Carbon |
| Cross-family review, stubdomain and PCI bundle | Gemini 4 Carbon |
| Cross-family review, firewall bundle and this report | Gemini 4 Neon |
| Patches, tests, harnesses and this report | Claude Sonnet 5.5 |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found bugs, Claude Sonnet 5.5 wrote patches and report, Carbon and Neon reviewed it.
