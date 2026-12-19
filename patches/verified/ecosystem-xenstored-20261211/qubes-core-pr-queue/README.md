# Qubes core patches prepared as pull requests (11 December 2026)

These eleven patches for QubesOS repositories, each with one purpose, were prepared as pull request candidates on 11 December 2026. They were made with `git format-patch`. Most went upstream in revised form that day, as the pull requests named below. [docs/submissions.md](../../../../docs/submissions.md) lists each pull request's current status.

Each patch applies with `git am` on its listed base and has a subject of at most 60 characters. Each container test fails before the fix and passes after. PGP-sign these unsigned files before pushing. They also skipped the separate hostile re-review of the main bundle in the [parent folder](../README.md), so read the test notes before relying on them.

## The patches

### 01: `qvm-start-daemon: skip stubdom GUI in audio-only qube`

Patch [`01-qubes-core-admin-client-qvm-start-daemon-audio-only-spawn.patch`](01-qubes-core-admin-client-qvm-start-daemon-audio-only-spawn.patch) for `qubes-core-admin-client` `9bd168a068`. Tests: New `test_043` fails before, 28 passed after; `pylint` 10.00. Related: qubes-issues#10534 (the same fix was proposed there).

Sent reworked on 11 December 2026 as [qubes-core-admin-client#544](https://github.com/QubesOS/qubes-core-admin-client/pull/544), which marmarek merged on 19 December 2026.

### 02: `shmoverride: work without privcmd for grant mappings`

Patch [`02-qubes-gui-daemon-shmoverride-optional-privcmd-9717.patch`](02-qubes-gui-daemon-shmoverride-optional-privcmd-9717.patch) for `qubes-gui-daemon` `4d8c2519ec`. Tests: `test-shmoverride.c`: no-privcmd and cleanup cases fail before, pass after. Related: [#9717](https://github.com/QubesOS/qubes-issues/issues/9717).

Sent reworked on 11 December 2026 as [qubes-gui-daemon#199](https://github.com/QubesOS/qubes-gui-daemon/pull/199), which is open.

### 03: `pulse: coalesce VM cork/record commands per batch`

Patch [`03-qubes-gui-daemon-pacat-cmd-flood-coalesce.patch`](03-qubes-gui-daemon-pacat-cmd-flood-coalesce.patch) for `qubes-gui-daemon` `4d8c2519ec`. Tests: ASan/UBSan: late CORK/UNCORK aborts `main`, passes after; 10 other scenarios clean. Related: Merges cleanly with `qubes-gui-daemon#198`.

Not sent as such. [qubes-gui-daemon#200](https://github.com/QubesOS/qubes-gui-daemon/pull/200), opened on 11 December 2026 and still open, fixes the abort on cork commands in its own way.

### 04: `ext: sync guivm/audiovm tags when cloning properties`

Patch [`04-qubes-core-admin-dispvm-sync-audiovm-guivm-tags-on-clone.patch`](04-qubes-core-admin-dispvm-sync-audiovm-guivm-tags-on-clone.patch) for `qubes-core-admin` `e27c86b604ad`. Tests: `qubes.tests.run` in a Fedora 45 container. Related: [Advisory 49](../../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md).

Sent reworked on 11 December 2026 as [qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014), which is open.

### 05: `dispvm: refresh preloads on template firewall or tag change`

Patch [`05-qubes-core-admin-preload-dispvm-refresh-on-firewall-and-tag-change.patch`](05-qubes-core-admin-preload-dispvm-refresh-on-firewall-and-tag-change.patch) for `qubes-core-admin` `e27c86b604ad`. Tests: Same. Related: Advisory 49; leaves rule expiry to open PR `qubes-core-admin#999`.

Sent reworked on 11 December 2026 as [qubes-core-admin#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015), which is open.

### 06: `network: load qubes-ipv6-disabled.nft when IPv6 is off`

Patch [`06-qubes-core-agent-linux-ipv6-disabled-ruleset-check.patch`](06-qubes-core-agent-linux-ipv6-disabled-ruleset-check.patch) for `qubes-core-agent-linux` `573c5c057134`. Tests: Unit tests; `nft -c`; network-namespace packet test. Related: Advisory 49; also cherry-picks on `release4.3`.

Sent on 11 December 2026 as [qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710), with the same subject. It is open.

### 07: `network: flush port-53 conntrack flows on DNS DNAT change`

Patch [`07-qubes-core-agent-linux-dnat-to-ns-flush-dns-conntrack.patch`](07-qubes-core-agent-linux-dnat-to-ns-flush-dns-conntrack.patch) for `qubes-core-agent-linux` `573c5c057134`. Tests: Unit tests; network-namespace packet test; `pylint`. Related: Advisory 49.

Sent reworked on 11 December 2026 as [qubes-core-agent-linux#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711), which is open.

### 08: `daemon, agent: chunk control-vchan payloads over 4 KiB`

Patch [`08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch`](08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch) for `qubes-core-qrexec` `af105736920a`. Tests: ASan/UBSan 4,096-byte ring harness fails before, 12,000-byte trigger delivered after; Fedora 41 and 44 builds with `-Werror`.

Sent as [qubes-core-qrexec#261](https://github.com/QubesOS/qubes-core-qrexec/pull/261), with the same subject. It was closed unmerged.

### 09: `policy.RegisterArgument: validate tokens and set mode 0664`

Patch [`09-qubes-core-qrexec-register-argument-validate-and-mode.patch`](09-qubes-core-qrexec-register-argument-validate-and-mode.patch) for `qubes-core-qrexec` `af105736920a`. Tests: New test fails before (an injected `u2f.Authenticate+injected` token is accepted and the file is created `0600`), passes after. Related: Needs a one-line context backport for `release4.3`.

Sent reworked on 11 December 2026 as [qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), which is open.

### 10: `daemon: add per-VM dom0 quotas and non-blocking Xen vchan`

Patch [`10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch`](10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch) for `qubes-core-qubesdb` `ec6e82998c4a`. Tests: ASan/UBSan test passes 1 of 6 checks before, 6 of 6 after; Fedora 41 and 44 builds. Related: Overlaps open PR `qubes-core-qubesdb#80` in two files.

The per-qube limit was sent reworked on 11 December 2026 as [qubes-core-qubesdb#88](https://github.com/QubesOS/qubes-core-qubesdb/pull/88), which is open.

### 11: `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs`

Patch [`11-qubes-core-vchan-xen-evtchn-status-9717.patch`](11-qubes-core-vchan-xen-evtchn-status-9717.patch) for `qubes-core-vchan-xen` `6a629c8bd911`. Tests: `-Wall -Wextra -Werror` builds on Fedora 41 and 44 against stock and patched `<xen/evtchn.h>`; ASan/UBSan harness. Related: [#9717](https://github.com/QubesOS/qubes-issues/issues/9717); needs the Linux `IOCTL_EVTCHN_STATUS` ioctl; overlaps open PR `qubes-core-vchan-xen#48`.

Not among the pull requests listed in [docs/submissions.md](../../../../docs/submissions.md).

The checksums are in [`SHA256SUMS.txt`](../SHA256SUMS.txt) of the parent folder.

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
