# Audit update 29 December 2026: Wave 19, four compositional tracks

Wave 19 read four areas where Qubes OS components meet: Qubes Windows Tools, the network and Whonix firewall stack, qrexec with the GUI protocol, and the dom0 desktop tools with the builder. We did not demonstrate a break of a Qubes isolation boundary on a running system, so none of the 26 verified bugs is a security advisory.

Every candidate was checked against the current upstream code, against our earlier submissions and against the Qubes threat model. A second reviewer from a different model family then re-ran all test programs and re-read the cited code on the exact commits. That review confirmed 20 items and corrected 6. It dropped none. The test programs and the disassembly of the shipped Windows Tools binaries are in [proofs/wave19-harnesses-2026-12-29](../../proofs/wave19-harnesses-2026-12-29).

Three Windows Tools items sit in Xen Windows PV drivers and a shared Windows library. The driver items need a report to Xen Windows PV first, and we have paused new upstream submissions. All 26 items stay in this tracker and we opened no tickets. [submissions.md](../submissions.md) lists every issue and pull request the audit has opened so far.

| Area | Bugs that stay here | In shipped Qubes OS 4.3.2 |
|---|---:|---|
| Qubes Windows Tools | 7 | Yes, in Windows Tools 4.2.2 and 4.3.0, which you install yourself |
| Network, Whonix and Mirage firewall | 7 | Three in default behaviour, four need an opt-in or the Mirage firewall |
| qrexec, qubesdb, vchan and GUI | 7 | Five, one only on the R4.4 main branch, and one in the unshipped socket transport |
| Dom0 desktop, i3, Salt and builder | 5 | One, the rest are opt-in or build-time |

## Defensive patches for these findings

Fifteen of the 26 items have a defensive patch and a test in five proof bundles of this tracker. The other 11 items, including the Whonix, Mirage client, `qubesdb` and Ansible ones, have none.

| Item | What the patch changes | Proof bundle |
|---|---|---|
| Format string in the Windows logging library | Passes the message to `fwprintf` with an `L"%s"` format | [Windows Tools bundle][pb-b1] |
| `xenvbd` ignores a failed grant revocation | Keeps the pages of a grant whose revocation failed | [Windows Tools bundle][pb-b1] |
| `xenvbd` bounce pages, sub-page grants and kernel pointer ids | Zeroes bounce pages, copies short segments and puts a slot number in the request id | [Windows Tools bundle][pb-b1] |
| Mirage NAT reply entries | Removes the paired reply entries when a client is removed | [Mirage firewall and GUI bundle][pb-b5] |
| Anti-spoofing list with `net.fake-ip` | Lists the real address of the qube, not the fake one | [Mirage firewall and GUI bundle][pb-b5] |
| Rule number gap in the Mirage firewall and one-family DNS names on Linux | Reads every numbered rule in key order, and keeps the other address family when a name has one record type only | [Mirage firewall and GUI bundle][pb-b5] |
| `uuid:` target of `admin.vm.Console` | The policy reports the qube name, so both spellings use one lock | [policy, qrexec and i3 bundle][pb-b4] |
| `+text` and `+image` paste rules for a GUI qube | Adds both arguments to the paste rule of the Salt template | [GuiVM, reconnect, installer and builder bundle][pb-b7] |
| GUI agent reconnect | Returns to the main loop after a reconnect, keeps the old clipboard on a cut read, replays windows oldest first, and fixes the failed vchan use and the double close | [GuiVM, reconnect, installer and builder bundle][pb-b7] |
| vchan connect wait and logger descriptor | Waits for the client, treats a failed wait as a failure and no longer writes to descriptor 0 | [policy, qrexec and i3 bundle][pb-b4] |
| `icon-sender` truncated icons and mask stride | Sends no short frame and uses the right row length for old X icon masks | [Mirage firewall and GUI bundle][pb-b5] |
| Policy row order in Global Config | Keeps the file order when a policy tab is saved | [policy, qrexec and i3 bundle][pb-b4] |
| i3 floating window and `_QUBES_LABEL` | Reads the label only when it has four bytes and keeps a floating window inside the workspace | [policy, qrexec and i3 bundle][pb-b4] |
| Arch `pacman.conf` without `SigLevel` | Requires signed packages from both Qubes repositories | [MMIO, builder, Thunderbird and purge bundle][pb-b3] |
| `update-templates-cache` prune step | Prunes every template, not only the last one | [GuiVM, reconnect, installer and builder bundle][pb-b7] |

Each patch is a defensive fix with a test that fails on the unpatched source and passes with the fix. The tests are unit, sanitizer and model harnesses that ran on a build host. None ran on a Qubes OS system, on Xen or in a Windows qube. These are not Qubes Security Bulletins. We have not sent them upstream, because new upstream submissions are paused, and they carry no `Signed-off-by`, so a person has to review them first. Each bundle page names the model from another family that reviewed it and lists what its tests did not cover. The reviewer did not see the final revision of the Windows Tools bundle and the policy bundle, and their pages say so.

[pb-b1]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/30836b4cb/proofs/windows-tools-log-xenvbd-20261229
[pb-b3]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0ac9146adc43/proofs/qubes-defensive-mmio-builder-thunderbird-purge-20261229
[pb-b4]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/1d812736e031/proofs/qubes-defensive-policy-qrexec-i3-20261230
[pb-b5]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/90e2ff5393ed/proofs/qubes-defensive-mirage-firewall-gui-20261230
[pb-b7]: https://github.com/faycalbaklouti/qubes-os-security-lab/tree/0dc1032a99e7/proofs/qubes-defensive-guivm-reconnect-anaconda-builder-20261230

## Qubes Windows Tools

We read the Windows Tools sources and the Xen Windows PV drivers. We then unpacked the Windows Tools 4.2.2 and 4.3.0 packages and disassembled the shipped binaries. The logging library is byte-identical in both versions, and both `xenvbd` builds have the bugs below. We did not run a Windows qube, so every item here rests on source, installer tables, disassembly and small C models.

Three items could matter to a user who installs these tools.

### Format string in the logging library

When a log file is open, the Windows logging library passes the finished message to `fwprintf` as the format string, without an `L"%s"` argument. File names sent by another qube end up in that message, so a name with `%` in it is read as format directives. The file helpers write stderr to qrexec, which returns it to the other qube.

The attacker is a qube that sends files to a Windows qube, or receives files from it, and the user has accepted the transfer. It can read stack values from the helper process, such as addresses, through the returned error text. The installer sets log level 3 and a log directory on the `Q:` volume, so the log file opens in the normal setup. We did not test on Windows whether a non-administrator can open that directory. The C runtime also blocks the `%n` write. The fix is two added `L"%s"` arguments, and we rate the item low.

### The `xenvbd` driver ignores a failed grant revocation

`GranterPut()` discards the result of `RevokeForeignAccess`. The only check is an `ASSERT`, which release builds remove. In both shipped drivers the call result is dropped at all five places where the function is inlined. When the block backend still has the page mapped, the page goes back to Windows while the backend can read and write it.

The attacker is a compromised qube that provides a block device, such as `sys-usb`, and is attached to a Windows qube with `qvm-block`. It must keep a grant mapped across a request. We have source and disassembly evidence and no run on a live Windows qube. Xen upstream does not list Windows PV frontends as security-supported against a hostile backend, which is why Xen Windows PV hears about it first.

### The `xenvbd` driver shares bounce pages and sub-page grants

The driver keeps one cache of bounce pages for all its disks and does not zero a page before reuse. Reads that are sector aligned but smaller than a page grant the whole 4 KiB page. The request id on the ring is a kernel pointer.

A hostile block backend can read stale data from the system disk through reused pages, plus neighbouring memory and a kernel address. The first reviewer raised the item to high because the grant is also writable. We kept it at medium. The Xen block protocol grants whole pages by design, and nobody has tested the overwrite on a live system.

### Four hardening items

| Where | What goes wrong | Reach |
|---|---|---|
| `qrexec-wrapper` | Logs a stderr buffer that has no terminator, skips length checks on two message types, and busy-waits on a closed vchan | The local log and one session |
| `qrexec-agent` | Prefers rule files from the user-writable `Q:` volume over Program Files, and keeps a stale remote domain variable | Privilege inside one Windows qube |
| RPC helpers | A long path prefix mismatch, `FAILED()` applied to a `DWORD`, a NULL callback in `open-in-vm`, and an unchecked icon prefix | Fail closed or functional |
| `gui-agent` | The modifier key sync tests the loop index instead of the key code, and send errors are ignored | Functional |

### Clean surfaces

We read the file receiver path handling, the vchan library, the block driver ring parser, the network and interface drivers, the installer packaging and `qvm-create-windows-qube`. We found nothing new there.

## Network, Whonix and Mirage firewall

This track combined the Linux firewall agent, the dom0 admin code, the Whonix firewall and the Mirage firewall. We ran Linux tests and a container build of the Mirage firewall with the real NAT library. Seven bugs came out.

| Where | What goes wrong | Where it applies |
|---|---|---|
| Mirage firewall and its NAT library | When rules tighten, the cleanup deletes outbound entries but not the inbound reply entries. A host that the new rules block keeps sending TCP, UDP and ICMP to the client. | Opt-in community unikernel |
| `qubes-core-admin` | The anti-spoofing list holds the fake IP instead of the real address of each qube, so halted qubes are not covered and the fake IP is blocked for others. | Needs `net.fake-ip` |
| `qubes-core-admin` NetVM switch | A running qube is attached to its new NetVM before the firewall rules are written, and an old NetVM keeps old rules for a qube. | Needs several admin steps |
| Dual-stack rules | A rule number gap cuts the later rules in the Mirage firewall. A hostname with only an A or only an AAAA record blanks the other address family on Linux. | Mirage for the gap, default on Linux, and both fail closed |
| `whonix-gateway` | It advertises `qubes-firewall` support, so Qube Settings hides its warning that firewall rules do not apply. | Default, a warning only |
| Whonix `timesync-fail-closed` | The mode accepts all loopback traffic, so local Tor ports stay open until the clock sync succeeds. | Opt-in mode, local processes only |
| Mirage firewall clients | Two VIFs with one IP evict the live client and trip an assertion. IPv4 options that need a 4-byte pad produce overlapping fragments. | Opt-in community unikernel |

The first three rows can let traffic through that the rules should block. Each needs an earlier flow, an opt-in feature or several admin steps. The rest fail closed or affect a warning or local processes.

Eight surfaces came back clean. They were the flowtable offload against the anti-spoof rules and the connection tracking drops across ten IP protocols. They also covered odd CIDR host bits, the Whonix IPv6 link-local case and Tor stream isolation in the Whonix gateway. The last three were the local forwarders under the fail-closed mode, the Mirage DNS port isolation, and ICMP errors for related connections.

## qrexec, qubesdb, vchan and the GUI protocol

This track read the same wire protocols from both ends, with the qrexec policy engine, the dom0 admin API, `qubesdb`, the vchan library and the GUI daemon, agent and protocol header. Seven bugs came out, and all are reliability or hardening bugs.

| Where | What goes wrong | Where it applies |
|---|---|---|
| qrexec policy and `admin.vm.Console` | A target written as `uuid:` is not turned into the qube name, so the console lock file differs between the two spellings and two allowed callers can attach to one console. | Default, needs a second allowed caller |
| GUI daemon and the Salt template for a GUI qube | The daemon asks policy with `+text` and `+image` arguments. A rule with an explicit `+` does not match them, and the default rule then asks, which counts as allow for this check. | R4.4 main only |
| GUI agent reconnect | After a good reconnect the agent exits anyway. Window replay order drops transient-for hints. One call has no NULL check, and one file descriptor is closed twice. | Default, the double close on main only |
| X11 dummy driver and `xf86-input-mfndev` | The `xf86-input-mfndev` code queues a pixmap for acknowledgement before the size check, and the dummy driver reaches it. Acknowledgements then shift and grant pages stay pinned inside the same qube. | Default |
| vchan connect wait | A server wake-up counts as connected, a hangup makes the loop spin, and a zero logger descriptor writes to descriptor 0. | Default |
| `qubesdb` and vchan-socket | A zero-byte write blocks in the socket library while `qubesdb` expects it not to. | Unshipped socket transport, and local sockets after header rejection |
| `icon-sender` | A non-square legacy mask raises an error, and a truncated icon sends a short frame that desynchronises the receiver. | Default |

Four surfaces came back clean. They were the service name sanitising and length limits in the qrexec daemon, the fork server handling, the message size checks across the GUI protocol header, daemon and agent, and the `qubesdb` header checks.

## Dom0 desktop tools, i3, Salt and the builder

This track covered the dom0 desktop managers, the opt-in i3 window manager, the Salt and Ansible tooling and `qubes-builderv2`. Five bugs came out.

| Where | What goes wrong | Where it applies |
|---|---|---|
| `qubes-global-config` | The policy list sorts its rows, so the saved file order differs from the order that qrexec evaluates. | Default 4.3.2 |
| i3 window manager patch | A floating window can push its title bar and borders off screen over the bar. One property read can run past the end, and a missing label falls back to the dom0 colour. | Opt-in window manager |
| `qubes-builderv2` Arch template | The `pacman.conf` template has no `SigLevel` for the two Qubes repositories, so unsigned packages are accepted at build time. | Build infrastructure |
| `update-templates-cache` | The prune step runs once after the loop, so only the last template is pruned. The script also lacks `nullglob` and pipes names to `xargs` without `-0`. | Build infrastructure |
| Ansible collections | A playbook names a connection plugin that does not exist, and the strategy guard plugin names do not line up. | Opt-in setup |

The `qubes-global-config` bug matters most for a default install. Take a file copy policy with a deny rule for any qube copying to `vault`, followed by an allow rule for `work` copying anywhere. The raw text view shows the deny rule first, but the saved file puts the allow rule first. A copy from `work` to `vault` then goes from denied to allowed after one save. It needs an administrator to save the tab, so an untrusted qube cannot trigger it. The same tool also merges two device assignments into one row when they share a wildcard device and port on different backends.

Eight surfaces came back clean. They were the appmenu receive and sync code, the app menu, `qubes-manager`, the KDE integration, the RPM and Arch template builders, the Salt tools and the Salt base pillars.

## What the second review changed

The second review corrected six items. It lowered the logging format string to low, and it kept the shared bounce page item at medium instead of high. It narrowed the device assignment claim in `qubes-global-config` to wildcard devices. It also gave the right source lines for three `qubes-core-admin` network items. It dropped no item.

## What this changes for readers

No fixed package exists for any of these bugs, and we have not submitted them upstream. Nothing here asks you to change a default install.

If you run a Windows qube, keep block devices from untrusted qubes away from it. Accept files only from qubes you trust. If you use `qubes-global-config`, read the saved policy file after you save a policy tab and check that the deny rules still come first.

## Source references

The commits we read, all of them full SHAs:

| Repository | Commit |
|---|---|
| `qubes-windows-utils` | [`4bc6bebc827e`](https://github.com/QubesOS/qubes-windows-utils/commit/4bc6bebc827efdca5b97f9136152ad97ba0bd731) |
| `qubes-core-agent-windows` | [`02d51a15f681`](https://github.com/QubesOS/qubes-core-agent-windows/commit/02d51a15f681ffc9207e2c02d823126c672c105d) |
| `qubes-vmm-xen-windows-pvdrivers` | [`b3a10ee8e659`](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/commit/b3a10ee8e6597fa43a1ed826b449a9e92c675e68) |
| `qubes-installer-qubes-os-windows-tools` | [`90dcb223b225`](https://github.com/QubesOS/qubes-installer-qubes-os-windows-tools/commit/90dcb223b225c55175b44704f8c3fd0deaefa582) |
| `qubes-gui-agent-windows` | [`e32cf3a072f7`](https://github.com/QubesOS/qubes-gui-agent-windows/commit/e32cf3a072f760793d6d1440830a6216ca95faf8) |
| `qubes-mirage-firewall` | [`6188bf46460b`](https://github.com/mirage/qubes-mirage-firewall/commit/6188bf46460ba53c27d2571d3a302d14c73def83) |
| `mirage-nat` | [`d73729355c32`](https://github.com/mirage/mirage-nat/commit/d73729355c327d4f43ddf75eed005344a4182c75) |
| `qubes-core-admin` | [`8e45f31d198d`](https://github.com/QubesOS/qubes-core-admin/commit/8e45f31d198d5e70a991e77ab38395ea60424ada) |
| `qubes-core-agent-linux` | [`b7b82087aaf3`](https://github.com/QubesOS/qubes-core-agent-linux/commit/b7b82087aaf33042bae818978a7606c12079c11d) |
| `qubes-core-admin-addon-whonix` | [`cc2b3689c8e0`](https://github.com/QubesOS/qubes-core-admin-addon-whonix/commit/cc2b3689c8e0b1f7776dd377043887e4b9302dff) |
| `whonix-firewall` | [`919cbd6973ba`](https://github.com/Whonix/whonix-firewall/commit/919cbd6973baddadbe5de26a5b292d3c031c22db) |
| `qubes-core-qrexec` | [`e0e9458a9e3a`](https://github.com/QubesOS/qubes-core-qrexec/commit/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770) |
| `qubes-core-vchan-xen` | [`866285adb878`](https://github.com/QubesOS/qubes-core-vchan-xen/commit/866285adb87896e3e25d97c5865e3fef1ec73689) |
| `qubes-core-vchan-socket` | [`e1da6dacf190`](https://github.com/QubesOS/qubes-core-vchan-socket/commit/e1da6dacf19056bfd4be4ecc43521bcba14e206d) |
| `qubes-core-qubesdb` | [`f018c1646439`](https://github.com/QubesOS/qubes-core-qubesdb/commit/f018c1646439f1c1ae9a655798e87d6211ca864f) |
| `qubes-gui-daemon` | [`04fa479dd3b6`](https://github.com/QubesOS/qubes-gui-daemon/commit/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6) |
| `qubes-gui-agent-linux` | [`da90c4ff73e9`](https://github.com/QubesOS/qubes-gui-agent-linux/commit/da90c4ff73e9db5f6a25971af29737cce039d149) |
| `qubes-gui-common` | [`f8237f662f1b`](https://github.com/QubesOS/qubes-gui-common/commit/f8237f662f1b8dd66388bad6616b5764be705a14) |
| `qubes-mgmt-salt-dom0-virtual-machines` | [`e0836d5424d9`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/commit/e0836d5424d984fa4e3ba69509889efd44bb7dfe) |
| `qubes-desktop-linux-manager` | [`29328b587ebc`](https://github.com/QubesOS/qubes-desktop-linux-manager/commit/29328b587ebcd80ad524d02ff3253600e35747ee) |
| `qubes-desktop-linux-i3` | [`40bb085eec2b`](https://github.com/QubesOS/qubes-desktop-linux-i3/commit/40bb085eec2b17b49bd18e3fb9315b575a9c53cc) |
| `qubes-builderv2` | [`2dfa6e104f91`](https://github.com/QubesOS/qubes-builderv2/commit/2dfa6e104f91eceb8e46bd37ed4d2a80be593f03) |
| `qubes-ansible-collections` | [`71aa2456e238`](https://github.com/QubesOS/qubes-ansible-collections/commit/71aa2456e23875fcb8353af684811cb7d800d214) |

<details>
<summary>Models used</summary>

| Step | Model |
|---|---|
| Network, Whonix and Mirage track | Gemini 4 Neon, then Gemini 4 Carbon after a content-filter stop |
| Windows Tools track | Gemini 4 Neon |
| qrexec, qubesdb, vchan and GUI track | Gemini 4 Carbon |
| Dom0 desktop, i3, Salt and builder track | Gemini 4 Carbon |
| Disassembly pass on the shipped Windows Tools binaries | GPT 6.3 Astra declined four turns, so Gemini 4 Neon did the pass |
| Earlier cross-family session on the Windows Tools installer | Claude Sonnet 5.5 and 5.6. A safety classifier stopped it before it wrote a verdict, and we reused only its decoded installer tables. |
| Re-run of the test programs, source and installer re-read, corrections and this page | Claude Sonnet 5.5 |
| Cross-family review of this page | Gemini 4 Carbon |
| Defensive proof bundle links and the paragraph above them | Claude Sonnet 5.5 |
| Cross-family review of those links and that paragraph | Gemini 4 Carbon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon found the items, Claude Sonnet 5.5 rechecked and wrote this page, Gemini 4 Carbon reviewed the text, GPT 6.3 Astra declined, Claude Sonnet 5.5 added the defensive proof bundle links in one pass afterwards, Gemini 4 Carbon then reviewed those links and that paragraph, and nothing was checked by hand.
