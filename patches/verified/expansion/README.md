# 204-Repository Expansion Verified Patch Suite (9 December 2026)

This directory holds the dual-reviewed (`anthropic/claude-fable-5-2` + `google/gemini-4-carbon`) patches produced during the 9 December 2026 expansion from 124 to **[204 synced Qubes OS, QubesOS-contrib, Whonix 18, Kicksecure, and Mirage Firewall repositories](../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)**:

| Subdirectory | Scope | Patch Files | Advisory & Verification Ledger |
|---|---|---:|---|
| [`e1-whonix-priv-browser/`](e1-whonix-priv-browser/README.md) | 14 Whonix 18 & Kicksecure privilege-separation, updater, and browser repositories (`setup-wizard-dist`, `tor-control-panel`, `tb-starter`, `tb-updater`, `open-link-confirmation`, `bindp`, `msgcollector`; 7 patched, 7 clean across 511 tracked files) | 7 | [`51-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md) · [Expansion ledger](../../../verification/verified-patches/expansion/README.md) |
| [`v3-windows-gui/`](v3-windows-gui/README.md) | `qubes-gui-agent-windows` (`v4.2.3` `e32cf3a072`, stacks in either order with `s7`) — `GW-1` in-guest resolution-shrink `context->GrantRefs` heap over-read fix | 1 | [`40-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md) · [Expansion ledger](../../../verification/verified-patches/expansion/README.md) |

Every subdirectory contains a `SHA256SUMS.txt` manifest (`sha256sum -c --strict SHA256SUMS.txt`) and `git am --whitespace=error` baselines from [`upstream-refs-2026-12-09-204repos.json`](../../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json).
