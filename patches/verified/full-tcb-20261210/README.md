# Diffs from the full-TCB audit, the Mirage OpenBSD flip and the `/dev/xen` research (10 December 2026)

These 19 verified `.diff` files come from the 15-track line-by-line and compositional audit of the whole trusted computing base (`238/238` repositories, `82/82` cross-boundary components) and the live dom0 proofs of [Traces 51–56](../../../traces/README.md). They also cover two research notes: the [audit of Mirage with an OpenBSD net qube](../../../docs/mirage-firewall-openbsd-flip-audit.md), and the [`/dev/xen/*` permission research](../../../docs/qubes-issue-9717-dev-xen-permissions-research.md) for [QubesOS/qubes-issues#9717](https://github.com/QubesOS/qubes-issues/issues/9717).

The first six fixes went upstream as PGP-signed pull requests, among them a split-gpg2 signing-prompt bypass. The rest are reference diffs, among them a Mirage firewall fix, two kernel backports and three `release4.3` reliability fixes.

## The diffs

| Diff | What it fixes |
|---|---|
| [01](01-qubes-app-linux-split-gpg2-11366-key-usage-main.diff) | A client qube can get RSA signatures without the signing prompt by asking the signing subkey to decrypt ([advisory 58](../../../advisories/02-outside-threat-model-worth-fixing/58-HIGH-OPTIN-split-gpg2-rsa-pkdecrypt-signing-subkey-bypass.md), opt-in). Target: `qubes-app-linux-split-gpg2` `main` (`c72f19ce`). |
| [02](02-qubes-core-admin-11365-clone-safe-duplicate-ip-main.diff), [03](03-qubes-core-admin-11365-clone-safe-duplicate-ip-r43.diff) | Prevents two qubes sharing a net qube from running with the same manually set IP, as can happen after cloning. Target: `qubes-core-admin` `main` (`cbc49fc8`) and `release4.3`. |
| [04](04-qubes-core-admin-addon-whonix-11308-anon-timezone.diff) | Enables `anon-timezone` by default in Whonix qubes. Target: `qubes-core-admin-addon-whonix` `main` (`cc2b3689`). |
| [05](05-qubes-desktop-linux-manager-365-gtk-utils-clipboard-main.diff), [06](06-qubes-desktop-linux-manager-365-gtk-utils-clipboard-r43.diff) | Text copied from dom0 has no size limit or global clipboard metadata entry. Target: `qubes-desktop-linux-manager` `main` (`d5aefb9d`) and `release4.3`. |
| [07](07-qubes-mirage-firewall-v2-openbsd-flip-and-dns-fail-closed.diff) | With an OpenBSD net qube behind Mirage: forwarding between clients, and `drop dsthost=` rules skipped when DNS fails ([advisory 57](../../../advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md)). Target: `mirage/qubes-mirage-firewall` (`1c582c82`). |
| [08](08-mirage-shared-memory-ring-v2-prod-bounds.diff) | An impossible producer index from the peer crashes the Mirage firewall, disconnecting all qubes behind it. Target: `mirage/shared-memory-ring`. |
| [09](09-issue-9717-linux-xen-evtchn-status-and-bind-static.diff) to [13](13-issue-9717-qubes-linux-kernel-drop-unrestricted.diff) | The `/dev/xen/*` steps of `#9717`: an event-channel status ioctl, `libvchan` without privcmd, root-only privcmd in qubes, and no `xen_privcmd.unrestricted`. Target: Linux `6.18.66`, `qubes-core-vchan-xen`, `qubes-linux-utils`, `qubes-gui-daemon`, `qubes-linux-kernel`. |
| [14](14-qubes-linux-kernel-61866-xsa545-xsa547.diff), [15](15-qubes-linux-kernel-61866-usbip-iso-mainline.diff) | Companion mainline backports, verified with `CONFIG_WERROR=y` ([Trace 52](../../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt)). Target: `QubesOS/qubes-linux-kernel` `stable-6.18` (`6.18.66-2`). |
| [16](16-securedrop-workstation-rebased-3adb253708.diff) | Rebased hardening patch from [advisory 55](../../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md) (`161` passed). Target: `freedomofpress/securedrop-workstation` (`3adb253708`). |
| [17](17-qubes-gui-agent-xen-hvm-stubdom-viewer-disconnect.diff), [18](18-qubes-vmm-xen-stubdom-linux-r43-complete.diff), [19](19-xen-419-r43-patch0301-subpage-mmio-write-offset.diff) | Reliability fixes with no security impact, and completeness of the `release4.3` backports. Target: `qubes-gui-agent-xen-hvm-stubdom`, `qubes-vmm-xen-stubdom-linux` (`release4.3`), `qubes-vmm-xen` (`release4.3`). |

Using `.diff` preserves historical `.patch` counts and the SHA-256 assertions of `pc-control-proofs`.

## Where they were sent

State on 18 December 2026, from [`docs/submissions.md`](../../../docs/submissions.md), the advisories and the [record of unsent patches](../../../docs/not-sent-accounting-2026-12-12.md):

| Diff | Upstream |
|---|---|
| 01 | [qubes-issues#11366](https://github.com/QubesOS/qubes-issues/issues/11366) (`P: default`) with PR [qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43), both open with no review. Also reported to `security@qubes-os.org` on 10 December 2026, with no reply. |
| 02, 03 | [qubes-issues#11365](https://github.com/QubesOS/qubes-issues/issues/11365) with the PGP-signed pull request [qubes-core-admin#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011), both open. CI passed (`success`) at publication. |
| 04 | For existing issue [#11308](https://github.com/QubesOS/qubes-issues/issues/11308): PR [qubes-core-admin-addon-whonix#32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32), open |
| 05, 06 | PR [qubes-desktop-linux-manager#365](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365), open. CI passed (`success`) at publication. |
| 07 | The DNS part is [mirage/qubes-mirage-firewall#239](https://github.com/mirage/qubes-mirage-firewall/issues/239), open; the maintainer's fix [#244](https://github.com/mirage/qubes-mirage-firewall/pull/244) isn't merged yet. Forwarding between clients is point 2 of [#238](https://github.com/mirage/qubes-mirage-firewall/issues/238), open. This audit's fix, [#242](https://github.com/mirage/qubes-mirage-firewall/pull/242), was closed in favour of the maintainer's fixes. |
| 08 | [mirage/shared-memory-ring#45](https://github.com/mirage/shared-memory-ring/issues/45) was closed as completed on 16 December 2026, and this audit's PR [#46](https://github.com/mirage/shared-memory-ring/pull/46) was closed without a merge |
| 09 | Two kernel patches went to xen-devel on 11 December 2026: `BIND_STATIC` hardening, then the new `IOCTL_EVTCHN_STATUS` ioctl ([advisory 28](../../../advisories/02-outside-threat-model-worth-fixing/28-LOW-LOCAL-linux-dom0-xen-core-gntalloc-gntdev-evtchn-privcmd.md#upstream)) |
| 10 | Reworked as [qubes-core-vchan-xen#49](https://github.com/QubesOS/qubes-core-vchan-xen/pull/49), open |
| 11, 13 | No submission is recorded |
| 12 | [qubes-gui-daemon#199](https://github.com/QubesOS/qubes-gui-daemon/pull/199), open |
| 14, 15 | No upstream submission is recorded |
| 16 | Not filed. SecureDrop Workstation maintainers were notified ([advisory 55](../../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md#fix-and-upstream)). A related fix for USB key export to a path containing a space is [freedomofpress/securedrop-workstation#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070) with PR [#2071](https://github.com/freedomofpress/securedrop-workstation/pull/2071), both open. |
| 17 | Not sent. A live run on bare-metal R4.3 on 12 December 2026 did not reproduce the viewer-disconnect crash: stock and patched stubdomains both kept the qube running ([record](../../../docs/not-sent-accounting-2026-12-12.md#3-c-qubes-stubdomain-repositories)). |
| 18 | `Patch0005` is tracked as minor issue [qubes-issues#11403](https://github.com/QubesOS/qubes-issues/issues/11403), open, with no pull request. The rest wasn't sent: it reads only trusted input from dom0. |
| 19 | No submission is recorded |

## Proofs

| Diff | Proof |
|---|---|
| 01 | [Trace 56](../../../traces/56-live-qrexec-11366-split-gpg2-rsa-signing-subkey-pkdecrypt.txt) |
| 02, 03 | [Trace 55](../../../traces/55-live-dom0-11365-clone-safe-duplicate-ip-firewall-guard.txt) |
| 04, 05, 06 | [Trace 54](../../../traces/54-live-dom0-11308-whonix-anon-timezone-and-gtk-utils-clipboard.txt) |
| 07, 08 | [Trace 51](../../../traces/51-live-booted-mirage-firewall-xen-unikernel-dns-proto-tcpdump.txt) and the [Mirage audit note](../../../docs/mirage-firewall-openbsd-flip-audit.md) |
| 09 to 13 | [Trace 53](../../../traces/53-nested-xen-issue-9717-dev-xen-privcmd-evtchn-status-and-bind-static.txt) and the [`/dev/xen/*` research](../../../docs/qubes-issue-9717-dev-xen-permissions-research.md) |
| 14, 15 | [Trace 52](../../../traces/52-live-dom0-open-prs-997-543-484-362-364-193-195-and-kernel-61866.txt) |

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
