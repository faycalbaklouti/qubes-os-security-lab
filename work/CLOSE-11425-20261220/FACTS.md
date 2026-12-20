# CLOSE-11425-20261220: is QubesOS/qubes-issues#11425 fixed?

No. On 20 Dec 20:33 UTC, `pacman -Syu` in a throwaway Arch Linux template on Qubes OS 4.3.2 still stops with the three errors from the issue. Nothing was queued, and the issue stays open.

## What "fixed upstream" can mean, and what each candidate shows

| Candidate | State on 20 Dec 2026 | Fixes R4.3 users? |
|---|---|---|
| Arch xorg-server provides | Arch fixed them in 26.1.0-2 on 18 Dec ("dynamically define ABI provides"). 26.1.0-4 in `[extra]` provides X-ABI-VIDEODRV_VERSION=28.0, XINPUT=26.0, EXTENSION=11.0. Our issue body already says this. besendorf's earlier comment (openqa-tests-qubesos#69, 17 Dec) called the old provides an "upstream bug", so "fixed upstream" probably means this Arch change. | No. With correct provides, pacman refuses the old qubes-vm-gui, which is the error in the issue. |
| QubesOS/qubes-gui-agent-linux#282 | Merged into `main` on 20 Dec 14:48 UTC (merge da90c4f, commit b110a79; `main` version 4.4.2). That is after besendorf's comment (19 Dec 20:29 UTC). Only `origin/main` contains b110a79. | Not yet. `release4.3` is still at a7528d1 (4.3.21, 3 Sep) with `X-ABI-VIDEODRV_VERSION<=25.2`, `XINPUT<=24.4`, `EXTENSION=10.0`. There is no PR against `release4.3` (anonymous API, 0 results). |
| Qubes R4.3 Arch repository | `qubes-r4.3-current`: newest qubes-vm-gui is 4.3.21-1 (built 9 Sep), db dated 16 Dec 19:55. `qubes-r4.3-current-testing`: newest also 4.3.21-1, db dated 17 Dec 14:08. Both 4.3.21-1 builds still require ABI <=25.2/<=24.4/=10.0. | No. |
| R4.4 Arch repository | archlinux.qubes-os.org has no r4.4 directory (only devel, r4.0 to r4.3). | Not applicable to R4.3. |

## Live re-run (method of ARCH-XORG26-20261218)

- Host: perf3bm, bare-metal Qubes OS 4.3.2, KSM off, dom0 boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd. No dom0 package change; SWAP.log has START/END lines.
- Qube: e2e-c11425-tpl, a throwaway clone of the host's `archlinux` template (4.3.0-202608190001, state 12 Dec: xorg-server 21.1.24-1, qubes-vm-gui 4.3.19-1). The clone had no network, so pacman read local copies of the databases fetched at 20:30 UTC on aws2 from geo.mirror.pkgbuild.com (lastupdate 2026-12-20T20:30:00Z) and archlinux.qubes-os.org. sha256: core.db 885a01aa..., extra.db 475544db..., multilib.db 947547b7..., qubes-r4.3-current.db d09d2d58...
- Resolver check in a clean Arch container with the same local package database, stock repos and with `qubes-r4.3-current-testing` added: both fail with the same three lines (logs/mirror.log).

Verbatim, in the qube (logs/t2b-syu.log):

```
:: Starting full system upgrade...
warning: qubes-vm-core: local (4.4.2-99.2) is newer than qubes-r4.3-current (4.3.48-1)
resolving dependencies...
looking for conflicting packages...
:: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
:: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
error: failed to prepare transaction (could not satisfy dependencies)
pacman rc=1
```

The qubes-vm-core 4.4.2-99.2 warning comes from an earlier lane's test package in that host's template. It doesn't affect the result: the failing dependency is qubes-vm-gui's, and the container check with the same db shows the same three lines.

The first run (logs/t2-syu.log) failed earlier, on a missing `qubes-r4.3-current.db.sig` in the local copy. That was my setup error; the second run had the signature and reached the real resolver error above.

Normal-use check: not meaningful, since nothing was upgraded. The qube started and qubes-gui-agent was `active`, but my window check found no terminal window, and the screenshot (2.4 KB) was not usable. I didn't debug this, because the update result already decides the item.

## What has to happen before #11425 can be closed

#282 (or the same change) has to land on `release4.3`, and a rebuilt qubes-vm-gui 4.3.x has to reach `qubes-r4.3-current` (or current-testing first). Then re-run this lane's test. Until then, the IgnorePkg workaround in the issue body is still what R4.3 users need.

## Reply to besendorf

None queued. Not needed: the issue body already says Arch fixed the provides and that R4.3 needs the backport and a rebuild. A follow-up comment would only repeat that. If the orchestrator wants to answer anyway, one possible fact line: "#282 is merged into main, but release4.3 and the R4.3 repository still have qubes-vm-gui 4.3.21-1, which needs ABI <=25.2, so `pacman -Syu` still fails on R4.3 as of 20 Dec." No text was prepared or style-checked for this.
