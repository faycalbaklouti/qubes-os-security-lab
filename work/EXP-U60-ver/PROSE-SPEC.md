# PROSE-SPEC for Claude Fable 5.1 / Opus 5.5 Writer (`EXP-U60-ver`)

Generated: 2026-12-15T13:24:04Z (internal spec only; Gemini wrote no user-facing `README.md` or tracker advisory).

## What to write (only if publishing a tracker note / proof folder)
- Target path if published: `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/README.md` (raw scrubbed logs are already staged in `proof-for-publish/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/` with `SHA256SUMS`, zero lab IPs/hostnames/instance IDs).
- Destination: tracker-only (`faycalbaklouti/qubes-os-security-lab`). Do **not** open a PR or issue on `QubesOS/*` (Qubes applies upstream Xen advisories via its own packaging/QSB process per `qubes-vmm-xen#229/#230`).

## Verified facts (incorporating EXP-U60-ver precision corrections & binary proof)
1. **Default-config gaps as of 2026-12-15 13:22 UTC (no QSB, no fixed R4.3 or R4.4 package yet):**
   - **XSA-537 (`CVE-2026-119786`) — `[sec:high]`:** Unpatched in `release4.3` (`9a0e6ec386ae`: `xen-hypervisor-4.19.6-5` current, `4.19.6-7` security-testing/current-testing) and `main` (`9b0525df4bcc`: `xen-hypervisor-4.22.0-1.18` rdevel). Proven in shipped `xen-syms` disassembly (`xenmem_add_to_physmap` calls `iommu_iotlb_flush` twice, never `iommu_iotlb_flush_all`), matched byte-for-byte (`sha256 03dbf51f...`, Build ID `0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`) to a live bare-metal Qubes R4.3.2 dom0 (`KSM=0`, Intel VT-d Shared EPT active). Affects default Qubes HVM PCI-passthrough qubes (`sys-net`, `sys-usb`) and their HVM Linux stubdomains (`XEN_DMOP_relocate_memory`) on both Intel VT-d and AMD-Vi (note: Qubes blocks PCI passthrough on PVH qubes via `qubes/ext/pci.py`). No mitigation.
   - **XSA-538 (`CVE-2026-119787`) — `[sec:high]`:** Unpatched in the same R4.3 and R4.4 branches and shipped RPMs (`p2m_pt_set_entry` has no `gfn >> 36` / `-EINVAL` check). Affects default Qubes HVM and PVH qubes on AMD and Hygon hosts (Intel EPT hosts are unaffected). No mitigation.
2. **Non-default / rare setups — `[sec:low]`:**
   - **XSA-534 (`CVE-2026-142561`):** Unpatched (`paravirt_ctxt_switch_to` writes full per-domain L4 entry at `0x820`), but shipped `mapcache_domain_init` compiles in the `NDEBUG` <= 5 TiB guard (`CONFIG_DEBUG=n`, `CONFIG_BIGMEM=n`), so only Meltdown-vulnerable Intel hosts with > 5 TiB RAM and XPTI active running 64-bit PV domains (HVM Linux stubdoms or PV qubes) are exposed.
   - **XSA-540 (`CVE-2026-142560`):** Unpatched (`gnttab_unpopulate_status_frames` / `free_xenheap_pages` still frees status frames), but mitigated by default in Qubes R4.3 and R4.4 via patch `1015` (`opt_gnttab_max_version = 1` verified in `.data.read_mostly` of all three shipped Xen RPMs and `xl info` reporting `gnttab-v1` only). Vulnerable only if an admin sets `gnttab=max-ver:2` on the Xen command line.
3. **Verified non-applicable / clean:**
   - XSA-533 (requires Xen >= 4.21 C xenstore-stubdom live update via `xen-9pfsd`; Qubes builds `build_stubdom 0` and runs `/usr/sbin/xenstored` in dom0), XSA-536 & XSA-541 (Arm-only), XSA-539 (requires `ms_vm_genid="generate"`; shipped libvirt `10.5.0-3` and `12.8.0-2.6` libxl driver binaries and Qubes `xen.xml` have zero `genid` support).
   - `qubes-linux-kernel` `7.3.9` (`869282a`), `6.18.68` (`bca48be`), `6.12.122` (`5c1ab40`) XSA-544/546 reverts are safe (XSA-544..547 all included upstream in `v7.3.9`, `v6.18.68`, `v6.12.122`).
   - `QubesOS/qubes-issues#11325` is not covered by XSA-533..541 (`xen.git` `master`/`staging` `217b999d4264` touches zero `ioreq.c` files).
   - `EXP-U16-01` recheck: R4.4 `rdevel` (`4.22.0-1.18`) still lacks XSA-524, 525, 535, 543 (duplicate of `EXP-U16-01`, tracker-only).
4. **Evidence tier & caveats to state plainly:** Upstream advisories + source/patch-apply + shipped RPM binary disassembly + live bare-metal R4.3.2 (`KSM=0`) read-only config/binary verification. No exploit was run.
5. **Models used line:** `Models used: finding by Claude Opus 5.5, GPT 6.3 Astra, and Gemini 4 Neon, verification by Gemini 4 Neon and Gemini 4 Carbon, text by <writer model>.`
