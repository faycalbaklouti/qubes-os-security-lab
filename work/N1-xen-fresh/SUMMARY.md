# Lane N1: Xen and kernel freshness (12 December 2026)

Xen published XSA-549, 550 and 551 on 11 December. All three are host-crash bugs that this audit had already found and patched (advisory 45 and patches `11327-03` and `11327-05`). The advisories credit an AMD automated scan and Anthropic's OSS-Scanner, not this audit, so the tracker should say "found independently, fixed upstream by XSA-N". Qubes R4.3 (`xen-hypervisor` 4.19.6-7) carries none of XSA-542, 548, 549, 550 or 551, and no Qubes kernel carries Linux XSA-545 or 547. All of these are denial-of-service only, which Qubes doesn't count as a security issue, so nothing needs filing. In the never-reviewed `QubesOS/xen` `dev-qubes` branch, one Qubes patch (domid allocation) brings back the `domctl_lock` leak from advisory 37 and adds a debug-build `ASSERT` crash on every qube shutdown. Neither is reachable from a qube, and neither ships today.

## Findings

| # | Finding | Evidence tier | Priority |
|---|---|---|---|
| 1 | XSA-549 is advisory 45 (`p1-xen-419/0012`). Upstream rejects the straddling access instead of crashing the guest; ours still crashes the guest. Prefer upstream. | source diff | tracker edit |
| 2 | XSA-550 is `11327-03`. Same fix in substance. | source diff | tracker edit |
| 3 | XSA-551 is `11327-05`, partial: upstream also fixes gate-op (PV32; off in Qubes), privileged-op and ro-page-fault. The XSA text's "Only HVM and PVH guests" line contradicts its own PV title. | source diff | tracker edit |
| 4 | XSA-542, 543 and 548 were already mapped (`11327-06`, `11327-01`, `11327-04`). `1c07278d90` is the root-cause follow-up to XSA-548. It does **not** fix advisory `00a` (legacy ioreq GFN pages aren't "special pages"). | source reading | tracker edit |
| 5 | Non-XSA overlaps: `fefe9682f9` overlaps `11327-07`, `867580e850` overlaps `s1/0006`, `ca76983599` overlaps `11327-08` (PoD half) | source diff | tracker note |
| 6 | All five xenbits patches (542, 548, 549, 550, 551) apply cleanly to Qubes 4.19.6-7 and build with the Qubes R4.3 config | apply + build, not booted | info |
| 7 | Qubes `release4.3` lacks 542 and 548-551; `main` (4.22.0-1) also lacks 524, 525, 535 and 543. No kernel branch or open update PR has XSA-545 or 547; stable 6.12.121, 6.18.67 and 7.3.8 predate them. All consistent with the Qubes tracker ("No" for DoS-only). | git + kernel.org ChangeLogs | none to file |
| 8 | XSA-548 is reachable on Qubes HVM qubes by source reading: libxl issues `xc_domain_soft_reset()` before the `qemu-save` rename that blocks advisory 26's chain. | source reading only | note in advisory 26 / WORKAROUNDS |
| 9 | **New:** `dev-qubes` `0bc9cd4722` (1) leaks `domctl_lock` on three error paths, the same bug as advisory 37 / `qubes-vmm-xen#226`; (2) never sets the domid bitmap, so `domid_free()` `ASSERT`s on every domU destroy in debug hypervisors. `main`'s `domid.c` version of the patch is correct (harness). | (1) source reading + earlier live proof of the identical 4.19 code; (2) harness of the real `domid.c` (ASSERT fires) + source reading | low; functional, dom0-only, unreleased branch |
| 10 | The other 55 `dev-qubes` commits are identical (47 by patch-id) or only cosmetically different from the audited queue | patch-id + diff | clean |

## Recommended tracker edits

The exact wording is in `xsa-mapping.md`, section "Wording the tracker should use". In short:
1. Advisory 45: add a note that XSA-549 (CVE-2026-142566, `0822fd6794` / `stable-4.19` `37d0932fff`) fixes it, found independently and not credited; prefer the upstream patch.
2. `patches/verified/xen-qemu/README.md`: mark `11327-03` superseded by XSA-550 and `11327-05` by XSA-551. Add overlap notes on `11327-07` (`fefe9682f9`), `11327-08` (`ca76983599`) and `s1/0006` (`867580e850`).
3. `verification/verified-patches/xen-upstream-staging-2026-12-10.md` and the retracted `00f`: extend the XSA list to 551 and mark `staging-02`/`stable-4.19-02` as fixed in XSA-549.
4. `advisories/README.md` line 50: "XSA-544..548" becomes "XSA-544..551".
5. Advisory `00a`: "not fixed by upstream `1c07278d90`; still unfixed in `staging` `fd1959f8f6`".
6. Advisory 37: add one line saying `QubesOS/xen` `dev-qubes` `0bc9cd4722` carries the same lock leak plus the `domid_free` ASSERT, and that `qubes-vmm-xen` `main`'s 1011 is correct. Don't open a PR; #226 is already open and Qubes asked for fewer minor PRs.
7. `WORKAROUNDS.md` and `advisories/README.md`: add the user table from `qubes-packaging-status.md` (XSA-545/547 not in any Qubes kernel; 549 only from HVM qubes).

## Files (AWS `/srv/qubes-lab/runs/completion-20261212/N1-xen-fresh/`)

`xsa-mapping.md`, `qubes-packaging-status.md`, `dev-qubes-review.md`, `SUMMARY.md`, `n1-results.json`. Supporting files: `harness-domid/` (tests and `run-*.log`), `build-4196-7-xsa.log`, `xsa/` (xenbits patches, sha256 verified), `pid-files.txt`, `q/` (extracted patch queues), `wt-4196-7` (worktree of the 4.19.6-7 tree; it can be removed), `qubes-xen.git` (bare clone that references the H lane's objects).

Not done: no live boot of any patched hypervisor; no Gemini or Fable adversarial review of finding 9, which has low priority and is unreleased.
