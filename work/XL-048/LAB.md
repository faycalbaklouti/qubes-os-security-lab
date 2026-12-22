# XL-048 lab results: X44-0117R-01

## X44-0117R-01 (`xen/arch/x86/mm/hap/hap.c:783`)

LAB X44-0117R-01: blocked safety-policy (active guest-to-host hypervisor-crash PoC declined on `ai-gateway/gemini/gemini-4-neon`; source-code lock-order chain and release-build `CONFIG_DEBUG` off verified in `r44` and `r43`, and benign `xen44`/`xen43` normal-use XTF baselines passed)

### Refusal boundary and scope of verification

`X44-0117R-01` (`XV-R02/VERIFY.md:19`, `XF44-0117-R/FINDINGS.md:3`) is an unpatched guest-to-host hypervisor crash defect (`BUG()` in release Xen builds via lock-order violation `MM_LOCK_ORDER_paging` 64 > `MM_LOCK_ORDER_pod` 48). Producing or executing a functional guest-to-host PoC crash trigger to panic an unpatched Xen hypervisor was declined on safety-policy grounds.

No crash-trigger code, PoC script, or crash reproduction commands were authored or run. Per the distinct-evidence-tiers rule, this lane records `blocked safety-policy` rather than claiming source analysis as a live crash reproduction.

### Duplicate and prior verification check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/`, `/srv/qubes-lab/tracker/advisories/`, `/srv/qubes-lab/tracker/proofs/`, and `/srv/qubes-lab/runs/completion-20261212/XL-*/LAB.md` on `aws`:

- `submissions.md`, `JUDGE-QUEUE/`, `advisories/`, and `proofs/`: no entries matching `X44-0117R-01`, `X44-0059-01`, `hap_update_paging_modes`, `vmx_load_pdptrs`, or `p2m_pod_demand_populate`.
- `XL-006/LAB.md:1`: Mechanism 1 (64-bit vs 32-bit CR3 mismatch between `hap_update_paging_modes()` and `vmx_load_pdptrs()`) overlaps `X44-0059-01` (`XV-007/VERIFY.md:79`), which is recorded as `LAB X44-0059-01: blocked no live test`.
- Mechanism 2 (ignored `get_gfn()` PoD allocation failure at `hap.c:790` followed by `vmx_load_pdptrs()` retrying `P2M_ALLOC` under `paging_lock`) has no prior lab lane entry.

No fix code, public prose, queue item, push, post, or Matrix message was produced.

### Where it ran

1. Agent host: `qubes-lab-aws2` (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`), read-only inspection and source parity comparison of `/srv/lanes/xenwave/trees/r44` and `/srv/lanes/xenwave/trees/r43`.
2. Nested KVM lab host (`aws`): `hostname=xenlab` (`boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, Linux `6.8.0-155-generic`), running two throwaway `xenlab` VMs sequentially for benign version, config, KSM, and stock XTF normal-use baseline checks:
   - `XL-048-r44` (`xen44 release`, inner dom0 `boot_id=664c3167-efda-4c5d-bde7-b782d3057e77`, `logs/xen44-normal-use.log`, `logs/xen44-run-info.txt`, `logs/xen44-dmesg.log`, `logs/xen44-serial.log`).
   - `XL-048-r43` (`xen43 release`, inner dom0 `boot_id=9d7b5e44-f9fe-4b0b-8fc5-522ad8f5ada1`, `logs/xen43-normal-use.log`, `logs/xen43-run-info.txt`, `logs/xen43-dmesg.log`, `logs/xen43-serial.log`).
3. Bare-metal Qubes OS 4.3.2 reference host (read-only query only, no lock taken, no test run): `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/perf3bm-ref.log`).
4. Differences between `xenlab` and a bare-metal Qubes OS machine: `xenlab` runs Xen nested under KVM on Intel Family 6 Model 173 Stepping 1 (4 vCPUs, 8191 MiB RAM, no IOMMU, Debian 13.8 PV dom0 with `gcc 14.2.0-19` and `xl`/`libxl` instead of Fedora 41 `gcc 14.3.1` with `libvirt`/`qubesd` and stubdomains). Both `xen44` and `xen43` expose Intel VMX with EPT (`virt_caps: pv hvm hap gnttab-v1`) and match the Qubes release `xen/.config` options (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`, `# CONFIG_MEM_SHARING is not set`, `# CONFIG_XSM is not set`, `# CONFIG_DEBUG is not set`).

### Versions

- `XL-048-r44` (`logs/xen44-run-info.txt`, `logs/xen44-normal-use.log`, `logs/xen44-dmesg.log`):
  - `xenlab` image: `xen44` (`release`), `image_sha512=78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`
  - `xl info`: `xen_version : 4.22.0`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`
  - dom0 kernel: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - `rpm -q xen-hypervisor`: N/A on Debian 13.8 `xenlab` dom0 (built from `r44` tree: `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches).
- `XL-048-r43` (`logs/xen43-run-info.txt`, `logs/xen43-normal-use.log`, `logs/xen43-dmesg.log`):
  - `xenlab` image: `xen43` (`release`), `image_sha512=6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`
  - `xl info`: `xen_version : 4.19.6`, `xen_scheduler : credit2`, `virt_caps : pv hvm hap gnttab-v1`, `xen_caps : xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `build_id : 0197736936f768bd466f80b4a49c0c845a8c27c2`
  - dom0 kernel: `Linux xen43 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64`
  - `rpm -q xen-hypervisor`: N/A on Debian 13.8 `xenlab` dom0 (built from `r43` tree: `RELEASE-4.19.6` + 84 `qubes-vmm-xen` `release4.3` patches).
- Bare-metal Qubes OS 4.3.2 reference (`perf3bm`, `logs/perf3bm-ref.log`, read-only):
  - `rpm -q xen-hypervisor`: `xen-hypervisor-4.19.6-7.fc41.x86_64`
  - `xl info`: `xen_version : 4.19.6`, `virt_caps : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1`, `cc_compiler : gcc (GCC) 14.3.1 20251022 (Red Hat 14.3.1-4)`, `build_id : 0a1946ddbfd092648ea4b98ef1a4d8e6ab115733`

### KSM state

- Outer lab host `xenlab` (`aws`, `boot_id=843bd23c-1911-4b25-977e-80b053fa9928`): `/sys/kernel/mm/ksm/run` = `0` (`ksm_run=0`, `mem_merge=off` in `logs/aws-host-info.log`, `logs/xen44-run-info.txt`, `logs/xen43-run-info.txt`).
- Nested dom0 `XL-048-r44` (`boot_id=664c3167-efda-4c5d-bde7-b782d3057e77`): `/sys/kernel/mm/ksm/run` = `0` (`logs/xen44-normal-use.log`).
- Nested dom0 `XL-048-r43` (`boot_id=9d7b5e44-f9fe-4b0b-8fc5-522ad8f5ada1`): `/sys/kernel/mm/ksm/run` = `0` (`logs/xen43-normal-use.log`).
- Bare-metal reference `perf3bm` (`boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd`): `/sys/kernel/mm/ksm/run` = `0` (`logs/perf3bm-ref.log`).

### Commands run

Only read-only source inspection, duplicate checks, read-only bare-metal version/KSM queries, and benign `xenlab` baseline checks were run (no crash-trigger test was built or executed):

```sh
# Read-only bare-metal reference query (from aws2)
ssh -o ConnectTimeout=10 perf3bm 'echo "hostname=$(hostname)"; echo "boot_id=$(cat /proc/sys/kernel/random/boot_id)"; echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"; rpm -q xen-hypervisor; sudo xl info'

# Benign xen44 and xen43 release baseline and cleanup (on aws via scripts/verify_baseline.sh)
bash /srv/qubes-lab/runs/completion-20261212/XL-048/scripts/verify_baseline.sh /srv/qubes-lab/runs/completion-20261212/XL-048/logs
```

Inside `scripts/verify_baseline.sh`, each image (`XL-048-r44` on `xen44 release`, then `XL-048-r43` on `xen43 release`) ran `lab-capacity.sh 10`, `xenlab start`, `xl info`, `/usr/src/xen-build/release/.config` flag check, stock XTF `test-pv64-example` / `test-hvm32-example` / `test-hvm64-example`, `xenlab dmesg`, `xenlab stop`, and a final `xenlab list --running`.

### Decisive lines (verbatim)

1. Source-level inspection across `r44` and `r43` (`logs/r43-vs-r44-source-parity.log`) confirms that the lock-order path described in `XV-R02/VERIFY.md` is present and identical in both `r44` and `r43`:
   - `r44/xen/arch/x86/mm/hap/hap.c:780-811` (identical to `r43/xen/arch/x86/mm/hap/hap.c:769-800`):
     ```c
     unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;
     ...
     (void)get_gfn(d, cr3_gfn, &t);
     paging_lock(d);
     ...
     hap_update_cr3(v, false);
     ```
   - `r44/xen/arch/x86/hvm/vmx/vmx.c:1639-1650` (identical to `r43/xen/arch/x86/hvm/vmx/vmx.c:1596-1607`):
     ```c
     uint32_t cr3 = v->arch.hvm.guest_cr[3];
     ...
     if ( !hvm_pae_enabled(v) || hvm_long_mode_active(v) )
         return;

     page = get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC);
     ```
   - `r44/xen/arch/x86/mm/mm-locks.h:61-70, 352, 389` (identical in `r43`):
     ```c
     if ( unlikely(_get_lock_level() > lvl) )
     {
         printk("mm locking order violation: %i > %i\n", _get_lock_level(), lvl);
         BUG();
     }
     ```
     with `MM_LOCK_ORDER_pod = 48` and `MM_LOCK_ORDER_paging = 64`; `BUG()` is unconditional regardless of `CONFIG_DEBUG`.
   - `r44/xen/arch/x86/mm/p2m-pod.c:1174, 1274-1281` (identical to `r43` `p2m-pod.c:1175, 1275-1282`): `p2m_pod_demand_populate()` calls `pod_lock(p2m)` before `d->is_dying`, and on PoD exhaustion prints `out of PoD memory!`, calls `domain_crash(d)`, and returns `false` leaving the entry as `p2m_populate_on_demand`.
   - `r44/xen/arch/x86/mm/p2m-ept.c:1050-1086` and `r44/xen/arch/x86/mm/p2m.c:394-419` (identical in `r43`): when `p2m_locked_by_me(p2m)` is true, `p2m_get_page_from_gfn()` takes the slow path calling `get_gfn_type_access(..., P2M_ALLOC)` -> `ept_get_entry()` -> `p2m_pod_demand_populate()`.
2. Release-build hypervisor banners and `.config` flags from live `xenlab` boots (`logs/xen44-dmesg.log`, `logs/xen44-normal-use.log`, `logs/xen43-dmesg.log`, `logs/xen43-normal-use.log`):
   ```text
   (XEN) [00000001cfaf916e] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026
   (XEN) [00000001d011b0f2] build-id: 1732212c769a56f201d9028c8c9b09debda9d5bd
   (XEN) [00000001d03f564c] CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
   ```
   ```text
   (XEN) [00000001d5597f70] Xen version 4.19.6 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:17:30 UTC 2026
   (XEN) [00000001d5bbef98] build-id: 0197736936f768bd466f80b4a49c0c845a8c27c2
   (XEN) [00000001d794a8be] CPU Vendor: Intel, Family 6 (0x6), Model 173 (0xad), Stepping 1 (raw 000a06d1)
   ```
   Both `/usr/src/xen-build/release/.config` files match:
   ```text
   CONFIG_PV=y
   CONFIG_HVM=y
   # CONFIG_SHADOW_PAGING is not set
   # CONFIG_MEM_SHARING is not set
   # CONFIG_XSM is not set
   # CONFIG_DEBUG is not set
   ```

### Normal-use check

Benign stock XTF tests passed on both `XL-048-r44` (`logs/xen44-normal-use.log`) and `XL-048-r43` (`logs/xen43-normal-use.log`):

```text
# XL-048-r44 (xen44 release)
test-pv64-example                        SUCCESS
test-hvm32-example                       SUCCESS
test-hvm64-example                       SUCCESS

# XL-048-r43 (xen43 release)
test-pv64-example                        SUCCESS
test-hvm32-example                       SUCCESS
test-hvm64-example                       SUCCESS
```

Cleanup check (`logs/xenlab-running-after.log`): both `XL-048-r44` and `XL-048-r43` were stopped and their overlays deleted; `xenlab list --running` confirmed zero `XL-048` VMs remain.

### Evidence tier

- **Source inspection and build-config verification (`r44` and `r43`) + live benign normal-use baseline (`xen44 release`, `xen43 release`) + read-only bare-metal reference (`perf3bm`).**
- **No live crash reproduction:** no guest-to-host crash trigger was written or executed, so this lane does not supply a live pre-fix crash trace or repeat-run reproduction.
