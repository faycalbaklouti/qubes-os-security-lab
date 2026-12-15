# XSA-534 (CVE-2026-142561) and XSA-540 (CVE-2026-142560) are unpatched for non-default Qubes setups

Qubes OS R4.3 and R4.4 Xen packages do not carry XSA-534 or XSA-540 yet. Default Qubes installations are not exposed unless the host meets a rare hardware or boot-option condition.

Recommended handling: tracker-only. Both items affect non-default setups only, and Qubes applies upstream Xen advisories through its own packaging process.

## XSA-534 (CVE-2026-142561)

On `release4.3` (`9a0e6ec386ae`), `xsa534-4.20.patch` applies cleanly forward and fails in reverse. On `main` (`9b0525df4bcc`), `xsa534.patch` applies cleanly forward and fails in reverse.

Both Qubes Xen builds disable `CONFIG_DEBUG` and `CONFIG_BIGMEM`. In `domain_page.c`, `mapcache_domain_init()` skips creating a PV mapcache on release builds unless host memory exceeds the 5 TiB directmap limit.

Qubes HVM Linux stubdomains and user-configured PV qubes run as 64-bit PV domains. On a Meltdown-vulnerable Intel host with more than 5 TiB of RAM and XPTI enabled, a compromised stubdomain or PV qube could infer host memory. Systems with 5 TiB or less RAM, Meltdown-immune Intel CPUs where Xen disables XPTI, and all AMD hosts are unaffected.

## XSA-540 (CVE-2026-142560)

The XSA-540 fix is absent from both `release4.3` and `main`. Whole-patch dry-run fails only on a comment hunk in `map_grant_ref()` due to post-release stable drift from commit `e0a0823ee0`. Every functional hunk applies cleanly forward (10 of 11 hunks on `release4.3`, 9 of 10 on `main`), and `gnttab_unpopulate_status_frames()` still frees status pages directly.

Default Qubes OS installations are mitigated. Both branches apply Qubes patch `1015`, which sets `GNTTAB_MAX_VERSION` to 1 and matches the upstream mitigation. Live `xl info` on bare-metal R4.3.2 reports `gnttab-v1` only.

An administrator can still re-enable grant table v2 via `gnttab=max-ver:2` on the Xen command line in `parse_gnttab()`. Hosts booted with that override remain vulnerable until Xen packages include XSA-540.

Models used: initial analysis and fetches by Claude Opus 5.5, continuation and kernel checks by GPT 6.3 Astra, final verification and internal reports by Gemini 4 Neon.
Written with AI assistance.
