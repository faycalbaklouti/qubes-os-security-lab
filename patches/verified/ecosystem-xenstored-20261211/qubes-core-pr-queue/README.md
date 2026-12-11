# Ready-to-submit Qubes core PR patches (11 December 2026)

Eleven single-purpose `git format-patch` commits for `QubesOS/*` repositories. Each applies with `git am` on the base below, has a subject of 60 characters or less, and was tested pre-fix fail, post-fix pass in a container. They are unsigned; they need a PGP signature before they are pushed.

These were prepared and tested as PR candidates. They did not go through the separate hostile re-review used for the main bundle in the [parent folder](../README.md), so read the test notes before relying on them.

| File | Repository and base | Subject | Tests | Related |
|---|---|---|---|---|
| [`01`](01-qubes-core-admin-client-qvm-start-daemon-audio-only-spawn.patch) | `qubes-core-admin-client` `9bd168a068` | `qvm-start-daemon: skip stubdom GUI in audio-only qube` | New `test_043` fails before, 28 passed after; `pylint` 10.00 | qubes-issues#10534 (the same fix was proposed there) |
| [`02`](02-qubes-gui-daemon-shmoverride-optional-privcmd-9717.patch) | `qubes-gui-daemon` `4d8c2519ec` | `shmoverride: work without privcmd for grant mappings` | `test-shmoverride.c`: no-privcmd and cleanup cases fail before, pass after | [#9717](https://github.com/QubesOS/qubes-issues/issues/9717) |
| [`03`](03-qubes-gui-daemon-pacat-cmd-flood-coalesce.patch) | `qubes-gui-daemon` `4d8c2519ec` | `pulse: coalesce VM cork/record commands per batch` | ASan/UBSan: late CORK/UNCORK aborts `main`, passes after; 10 other scenarios clean | Merges cleanly with `qubes-gui-daemon#198` |
| [`04`](04-qubes-core-admin-dispvm-sync-audiovm-guivm-tags-on-clone.patch) | `qubes-core-admin` `e27c86b604ad` | `ext: sync guivm/audiovm tags when cloning properties` | `qubes.tests.run` in a Fedora 45 container | [Advisory 49](../../../../advisories/02-outside-threat-model-worth-fixing/49-MEDIUM-preload-dispvm-stale-policy-iptables-ipv6-dnat-conntrack-and-whonix.md) |
| [`05`](05-qubes-core-admin-preload-dispvm-refresh-on-firewall-and-tag-change.patch) | `qubes-core-admin` `e27c86b604ad` | `dispvm: refresh preloads on template firewall or tag change` | Same | Advisory 49; leaves rule expiry to open PR `qubes-core-admin#999` |
| [`06`](06-qubes-core-agent-linux-ipv6-disabled-ruleset-check.patch) | `qubes-core-agent-linux` `573c5c057134` | `network: load qubes-ipv6-disabled.nft when IPv6 is off` | Unit tests; `nft -c`; network-namespace packet test | Advisory 49; also cherry-picks on `release4.3` |
| [`07`](07-qubes-core-agent-linux-dnat-to-ns-flush-dns-conntrack.patch) | `qubes-core-agent-linux` `573c5c057134` | `network: flush port-53 conntrack flows on DNS DNAT change` | Unit tests; network-namespace packet test; `pylint` | Advisory 49 |
| [`08`](08-qubes-core-qrexec-chunk-large-ctrl-vchan.patch) | `qubes-core-qrexec` `af105736920a` | `daemon, agent: chunk control-vchan payloads over 4 KiB` | ASan/UBSan 4,096-byte ring harness fails before, 12,000-byte trigger delivered after; Fedora 41 and 44 builds with `-Werror` | |
| [`09`](09-qubes-core-qrexec-register-argument-validate-and-mode.patch) | `qubes-core-qrexec` `af105736920a` | `policy.RegisterArgument: validate tokens and set mode 0664` | New test fails before (an injected `u2f.Authenticate+injected` token is accepted and the file is created `0600`), passes after | Needs a one-line context backport for `release4.3` |
| [`10`](10-qubes-core-qubesdb-dom0-quotas-and-nonblocking-vchan.patch) | `qubes-core-qubesdb` `ec6e82998c4a` | `daemon: add per-VM dom0 quotas and non-blocking Xen vchan` | ASan/UBSan test passes 1 of 6 checks before, 6 of 6 after; Fedora 41 and 44 builds | Overlaps open PR `qubes-core-qubesdb#80` in two files |
| [`11`](11-qubes-core-vchan-xen-evtchn-status-9717.patch) | `qubes-core-vchan-xen` `6a629c8bd911` | `vchan: use IOCTL_EVTCHN_STATUS for peer checks in VMs` | `-Wall -Wextra -Werror` builds on Fedora 41 and 44 against stock and patched `<xen/evtchn.h>`; ASan/UBSan harness | [#9717](https://github.com/QubesOS/qubes-issues/issues/9717); needs the Linux `IOCTL_EVTCHN_STATUS` ioctl; overlaps open PR `qubes-core-vchan-xen#48` |

Checksums are in the parent folder's [`SHA256SUMS.txt`](../SHA256SUMS.txt).
