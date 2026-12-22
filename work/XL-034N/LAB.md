# XL-034N lab results: X44-0254-01

LAB X44-0254-01: reproduced

## Where it ran

- **Environment**: Throwaway nested `xenlab` VM `XL-034N-r44` (`xen44` release build) on lab host `aws` (hostname `xenlab`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`; 4 vCPUs, 8191 MiB RAM, q35, `mem-merge=off`, `ICH9-LPC.noreboot=true`).
- **Boots** (each run started on a fresh `xenlab reboot XL-034N-r44 release` so `xenstored` began from an empty 20-node store):
  - Run 1 (`baseline-first`): `dom0_boot_id=6c26acd3-8291-4ed8-b76f-0a975397041f`, `xenstored` PID `676`
  - Run 2 (`collide-first`): `dom0_boot_id=70f12d80-9751-4e1b-9d03-8390dfb8d7ea`, `xenstored` PID `669`
  - Run 3 (`baseline-first`): `dom0_boot_id=a86323ee-65af-43c2-a379-101e43751b06`, `xenstored` PID `670`
- **Kit differences vs bare-metal Qubes OS**: Xen runs nested under KVM on `aws` rather than bare metal, so single-request wall timings carry nested-VM scheduling jitter (mitigated here by 20 interleaved rounds of 500 reads per run and 3 fresh-boot runs, plus `xenstored` `/proc/<pid>/schedstat` CPU nanoseconds and `journalctl` microsecond timestamps). dom0 is Debian 13 with `xl` and GCC 14.2.0 rather than Qubes dom0 (`libvirt`/`qubesd`, Fedora GCC 14.3.1), and there is no IOMMU. None of those differences affect the C `xenstored` hash table path (`tools/xenstored/hashtable.c:89`, `tools/xenstored/core.c:2312`): `xenstored` runs with stock default flags (`/usr/sbin/xenstored --pid-file /var/run/xen/xenstored.pid`) and the exact Qubes default per-domain quotas (`nodes=1000`, `memory=2621440`, `path-max=2048`, `node-size=2048`, `transactions=10`, `transaction-nodes=1024`). `r43` was not run live; direct tree comparison confirmed `r43/tools/xenstored/hashtable.c` is byte-identical to `r44` and `hash_from_key_fn()` (`r43/tools/xenstored/core.c:2290-2300`) is identical to `r44` (`core.c:2312-2322`).

## Versions

- **Image**: `xen44` release (`image_sha512`: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`), built from `/srv/lanes/xenwave/trees/r44` (Xen `RELEASE-4.22.0` + 64 `qubes-vmm-xen` `main` patches).
- **`xl info`**: `xen_version : 4.22.0`, `build_id : 1732212c769a56f201d9028c8c9b09debda9d5bd`, `cc_compiler : gcc (Debian 14.2.0-19) 14.2.0`, `virt_caps : pv hvm hap gnttab-v1`, `xen_scheduler : credit2`, `xen_commandline : placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`.
- **`rpm -q xen-hypervisor`**: not installed (Debian 13 `xenlab` dom0 installs Xen from `r44` via `make install-tools` and `/boot/xen-4.22.0.gz`).
- **dom0 kernel and XTF**: `Linux xen44 6.12.122+deb13-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.12.122-1 (2026-12-15) x86_64 GNU/Linux`; XTF `453490df6f65` in `/opt/xtf`.

## KSM state

- Lab host `aws`: `/sys/kernel/mm/ksm/run = 0`; QEMU started with `mem-merge=off` (`logs/xenlab-XL-034N-r44-info.txt`).
- Nested `xenlab` dom0: `/sys/kernel/mm/ksm/run = 0` recorded in `logs/x44-0254-01-run1.log`, `logs/x44-0254-01-run2.log`, `logs/x44-0254-01-run3.log`, and `logs/x44-0254-01-normal-and-env.log`.

## Test design and exact commands for re-testing against a fix

Two unprivileged PV64 XTF domains run against stock `xenstored` over their own real XenBus rings and event channels:

- `test-pv64-xl034n-reader` (`domB`, domid 1): creates `/local/domain/1/data/probe` (`"target_ok"`) and untargeted `/local/domain/1/data/ctrl` (`"ctrl_ok"`), then waits idle on `XS_WATCH` (`hypercall_poll`) until dom0 runs interleaved benchmarks (200 warmups, then 20 interleaved rounds of 500 `XS_READ`s = 10,000 reads each of `data/probe`, `data/ctrl`, and a missing sibling `data/APK7Ebks` whose 32-bit DJB2 hash equals `/local/domain/1/data/probe`, or non-colliding `data/miss0000` in baseline).
- `test-pv64-xl034n-writer` (`domA`, domid 2 or 3): under default quotas (`ACC_NODES=1000`, `ACC_MEM=2.5 MiB`, `ACC_PATHLEN=2048`, `ACC_NODESZ=2048`), creates an identical 980-node tree (`4` 450-byte prefix directories + `16` 8-byte bucket directories + `16 * 60 = 960` 20-byte leaf nodes; `994/1000` total nodes owned by `domA`; `1,861,210`/`1,861,211` bytes memory; every leaf path exactly `1,854` bytes, `1,838` bytes relative). In `baseline` mode all 960 leaves have distinct 32-bit DJB2 hashes (`unique_djb2=960`, `matches_target=False`); in `collide` mode `"Ez"`/`"FY"` 2-byte equal-hash pairs plus an 8-byte steering suffix give all 960 leaves the exact 32-bit DJB2 and `hashtable.c:hash()` value of `/local/domain/1/data/probe` (`djb2=0x8e4facd6`, `ht_hash=0x30cc8487`, `unique_djb2=1`, `matches_target=True`).
- In each phase, dom0 measures (a) `domB`'s 10,000-read interleaved `XS_READ` loop plus 5,000 interleaved dom0 `libxenstore` `xs_read` calls (`DOM0_XS_READ`), (a-long) `domA`'s 2,000 `XS_READ`s of a missing 1,854-byte long-prefix colliding leaf (`WRITER self_read`), (b) one `xenstore-control check` (`check_store()`) timed via wall clock, `/proc/<pid>/schedstat`, and `journalctl -u xenstored -o short-iso-precise` timestamps between `"Checking store ..."` and `"Checking store complete."`, and (c) one recursive `XS_RM` of `domA`'s 980-node subtree (`WRITER rm_tree`).

Exact commands on `aws` (with `R=/srv/qubes-lab/runs/completion-20261212/XL-034N`):

```bash
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 8
/srv/qubes-lab/xenlab/bin/xenlab start XL-034N-fix xen44 release
/srv/qubes-lab/xenlab/bin/xenlab copy XL-034N-fix $R/scripts/xl034n-writer /opt/xtf/tests/
/srv/qubes-lab/xenlab/bin/xenlab copy XL-034N-fix $R/scripts/xl034n-reader /opt/xtf/tests/
/srv/qubes-lab/xenlab/bin/xenlab copy XL-034N-fix $R/scripts/run_x44_0254_01.py /root/run_x44_0254_01.py
/srv/qubes-lab/xenlab/bin/xenlab ssh XL-034N-fix "make -C /opt/xtf -j4 && chmod +x /root/run_x44_0254_01.py"
/srv/qubes-lab/xenlab/bin/xenlab reboot XL-034N-fix release
/srv/qubes-lab/xenlab/bin/xenlab ssh XL-034N-fix "python3 /root/run_x44_0254_01.py --run-id run1 --order baseline-first"
/srv/qubes-lab/xenlab/bin/xenlab reboot XL-034N-fix release
/srv/qubes-lab/xenlab/bin/xenlab ssh XL-034N-fix "python3 /root/run_x44_0254_01.py --run-id run2 --order collide-first"
/srv/qubes-lab/xenlab/bin/xenlab reboot XL-034N-fix release
/srv/qubes-lab/xenlab/bin/xenlab ssh XL-034N-fix "python3 /root/run_x44_0254_01.py --run-id run3 --order baseline-first"
/srv/qubes-lab/xenlab/bin/xenlab xtf XL-034N-fix test-pv64-example
/srv/qubes-lab/xenlab/bin/xenlab stop XL-034N-fix
```

On a patched `xenstored` with a per-process keyed hash (such as SipHash with a random startup key), the DJB2-colliding names will no longer map to a single bucket, so `collide` and `baseline` timings for `check_store()`, `domB` `data/probe`, `WRITER self_read`, and `WRITER rm_tree` should converge to ~1.0x.

## Summary of 3-run measurements

| Metric | Run 1 (`baseline-first`) | Run 2 (`collide-first`) | Run 3 (`baseline-first`) | Collide / Baseline |
|---|---:|---:|---:|---:|
| `(b)` `check_store()` journal delta (`idle` / `baseline` -> `collide`) | `72 µs` / `9,603 µs` -> **`66,355 µs`** | `80 µs` / `7,742 µs` -> **`89,334 µs`** | `66 µs` / `9,383 µs` -> **`69,783 µs`** | **6.91x / 11.54x / 7.44x** |
| `(b)` `check_store()` `xenstored` CPU (`baseline` -> `collide`) | `9,755 µs` -> **`66,522 µs`** | `7,904 µs` -> **`89,497 µs`** | `9,550 µs` -> **`69,952 µs`** | **6.82x / 11.32x / 7.32x** |
| `(a)` `domB` `data/probe` 10k reads (`baseline` -> `collide`, ns/read) | `20,833` -> **`28,112`** (`ctrl` `21,438`, **+6.67 µs / +31.1%**) | `27,404` -> **`24,005`** (`ctrl` `20,924`, **+3.08 µs / +14.7%**) | `22,115` -> **`29,293`** (`ctrl` `23,480`, **+5.81 µs / +24.8%**) | **+3.1 to +6.7 µs/read vs `ctrl`** |
| `(a)` `domB` colliding-hash `ENOENT` 10k reads (`ctrl` -> `miss`, ns/read in collide) | `21,438` -> **`28,739`** (**+7.30 µs / +34.1%**) | `20,924` -> **`26,735`** (**+5.81 µs / +27.8%**) | `23,480` -> **`28,717`** (**+5.24 µs / +22.3%**) | **+5.2 to +7.3 µs/read vs `ctrl`** |
| `domA` long-prefix `self_read` 2k reads (`baseline` -> `collide`, ns/read) | `76,073` -> **`131,803`** (CPU `117.6` -> **`221.9 ms`**) | `60,946` -> **`130,690`** (CPU `107.3` -> **`231.5 ms`**) | `55,954` -> **`143,234`** (CPU `107.9` -> **`247.2 ms`**) | **1.89x / 2.16x / 2.29x CPU** |
| `domA` recursive `XS_RM` of 980 nodes (`baseline` -> `collide`, wall / CPU) | `8.71` -> **`39.10 ms`** (`9.02` -> **`39.32 ms`**) | `10.04` -> **`20.37 ms`** (`10.14` -> **`20.65 ms`**) | `12.42` -> **`37.92 ms`** (`12.75` -> **`37.99 ms`**) | **4.49x / 2.03x / 3.05x** |
| `domA` populate 980 nodes `xenstored` CPU (`baseline` -> `collide`) | `66.15` -> **`107.56 ms`** | `65.12` -> **`113.96 ms`** | `69.15` -> **`106.10 ms`** | **1.63x / 1.75x / 1.53x** |

**Mechanism note on sizing and Run 2 (`collide-first`)**:
- For `(a)` on a short cross-domain path (`/local/domain/1/data/probe`), `strcmp()` mismatches at byte 14 (`'1'` vs `'2'`/`'3'`) on every colliding entry, so walking 960 entries adds a consistent **~6–7 µs/read (+25% to +35%)** on top of ~21 µs guest IPC cost (and +1.3 to +3.9 µs/read on dom0's ~40 µs Unix-socket `xs_read`). On cold-boot `collide-first` (Run 2), `hashtable_expand()` moves and reverses bucket `0x30cc8487 % tablelength` at each prime resize (`193 -> 389 -> 769 -> 1543 -> 3079`), placing the pre-existing `data/probe` partway up the 961-entry chain (`+3.08 µs/read` vs `ctrl`, and reducing recursive `rm_tree` from `~38 ms` to `20.37 ms`), while the colliding-hash `ENOENT` path still traverses all 960 entries (`+5.81 µs/read`).
- When colliding paths share the ~1,825-byte prefix, `strcmp()` scans the full prefix on every chain entry, producing the much larger slowdowns measured in `WRITER self_read` (**+52–70 µs of `xenstored` CPU per unthrottled `XS_READ`**), `WRITER rm_tree` (**20–39 ms** vs **8.7–12.4 ms**), and `check_store()` (**66.4–89.3 ms** of uninterrupted single-threaded `xenstored` CPU per store check vs **7.7–9.6 ms** for identical-length non-colliding nodes, a **6.9x–11.5x** slowdown).

## Decisive lines (verbatim)

From `logs/xenlab-XL-034N-r44-dmesg.log`:

```text
(XEN) [00000001f71b689b] Xen version 4.22.0 (root@) (gcc (Debian 14.2.0-19) 14.2.0) debug=n Mon Dec 21 18:18:31 UTC 2026
(XEN) [00000001f889e7bf] Command line: placeholder console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
```

From `logs/x44-0254-01-run1.log` (`baseline-first`):

```text
=== RUN run1 order=baseline-first dom0_boot_id=6c26acd3-8291-4ed8-b76f-0a975397041f ksm=0 xenstored_pid=676 initial_nodes=20 ===
domB=1 target=/local/domain/1/data/probe djb2=0x8e4facd6 ht_hash=0x30cc8487 miss_collide=data/APK7Ebks
[idle] check_store wall_us=3571 cpu_us=172 journal_us=72
  J1: 2026-12-22T16:59:38.544817+00:00 xen44 xenstored[676]: Checking store ...
  J2: 2026-12-22T16:59:38.544889+00:00 xen44 xenstored[676]: Checking store complete.
[baseline] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=960 unique_ht_hash=960 matches_target=False
[baseline] [2026-12-22 16:59:39] READER bench tag=baseline nreads=10000 probe_us=208332 probe_ns=20833 ok_probe=10000 ctrl_us=213400 ctrl_ns=21340 ok_ctrl=10000 miss_us=213199 miss_ns=21319 ok_miss=10000 xenstored_cpu_us=616369
[baseline] DOM0_XS_READ nreads=5000 target_us=205254 target_ns=41050 target_cpu_ns=29165 ok_target=5000 ctrl_us=199636 ctrl_ns=39927 ctrl_cpu_ns=28146 ok_ctrl=5000
[baseline] [2026-12-22 16:59:40] WRITER self_read mode=baseline nreads=2000 enoent=2000 other=0 elapsed_us=152147 ns_per_read=76073 xenstored_cpu_us=117631
[baseline] CHECK_STORE wall_us=12931 cpu_us=9755 journal_us=9603
  J1: 2026-12-22T16:59:40.186186+00:00 xen44 xenstored[676]: Checking store ...
  J2: 2026-12-22T16:59:40.195789+00:00 xen44 xenstored[676]: Checking store complete.
[baseline] [2026-12-22 16:59:40] WRITER rm_tree mode=baseline ok=1 elapsed_us=8710 xenstored_cpu_us=9016
[collide] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=1 unique_ht_hash=1 matches_target=True
[collide] [2026-12-22 16:59:41] READER bench tag=collide nreads=10000 probe_us=281121 probe_ns=28112 ok_probe=10000 ctrl_us=214387 ctrl_ns=21438 ok_ctrl=10000 miss_us=287394 miss_ns=28739 ok_miss=10000 xenstored_cpu_us=719520
[collide] DOM0_XS_READ nreads=5000 target_us=217615 target_ns=43523 target_cpu_ns=29322 ok_target=5000 ctrl_us=211337 ctrl_ns=42267 ctrl_cpu_ns=27859 ok_ctrl=5000
[collide] [2026-12-22 16:59:42] WRITER self_read mode=collide nreads=2000 enoent=2000 other=0 elapsed_us=263606 ns_per_read=131803 xenstored_cpu_us=221854
[collide] CHECK_STORE wall_us=70048 cpu_us=66522 journal_us=66355
  J1: 2026-12-22T16:59:42.400660+00:00 xen44 xenstored[676]: Checking store ...
  J2: 2026-12-22T16:59:42.467015+00:00 xen44 xenstored[676]: Checking store complete.
[collide] [2026-12-22 16:59:42] WRITER rm_tree mode=collide ok=1 elapsed_us=39096 xenstored_cpu_us=39319
```

From `logs/x44-0254-01-run2.log` (`collide-first`):

```text
=== RUN run2 order=collide-first dom0_boot_id=70f12d80-9751-4e1b-9d03-8390dfb8d7ea ksm=0 xenstored_pid=669 initial_nodes=20 ===
[collide] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=1 unique_ht_hash=1 matches_target=True
[collide] [2026-12-22 17:00:01] READER bench tag=collide nreads=10000 probe_us=240057 probe_ns=24005 ok_probe=10000 ctrl_us=209245 ctrl_ns=20924 ok_ctrl=10000 miss_us=267356 miss_ns=26735 ok_miss=10000 xenstored_cpu_us=683781
[collide] [2026-12-22 17:00:02] WRITER self_read mode=collide nreads=2000 enoent=2000 other=0 elapsed_us=261380 ns_per_read=130690 xenstored_cpu_us=231461
[collide] CHECK_STORE wall_us=93203 cpu_us=89497 journal_us=89334
  J1: 2026-12-22T17:00:02.708589+00:00 xen44 xenstored[669]: Checking store ...
  J2: 2026-12-22T17:00:02.797923+00:00 xen44 xenstored[669]: Checking store complete.
[collide] [2026-12-22 17:00:02] WRITER rm_tree mode=collide ok=1 elapsed_us=20373 xenstored_cpu_us=20646
[baseline] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=960 unique_ht_hash=960 matches_target=False
[baseline] [2026-12-22 17:00:04] READER bench tag=baseline nreads=10000 probe_us=274043 probe_ns=27404 ok_probe=10000 ctrl_us=241566 ctrl_ns=24156 ok_ctrl=10000 miss_us=263845 miss_ns=26384 ok_miss=10000 xenstored_cpu_us=672794
[baseline] [2026-12-22 17:00:04] WRITER self_read mode=baseline nreads=2000 enoent=2000 other=0 elapsed_us=121893 ns_per_read=60946 xenstored_cpu_us=107285
[baseline] CHECK_STORE wall_us=10498 cpu_us=7904 journal_us=7742
  J1: 2026-12-22T17:00:04.666804+00:00 xen44 xenstored[669]: Checking store ...
  J2: 2026-12-22T17:00:04.674546+00:00 xen44 xenstored[669]: Checking store complete.
[baseline] [2026-12-22 17:00:04] WRITER rm_tree mode=baseline ok=1 elapsed_us=10044 xenstored_cpu_us=10144
```

From `logs/x44-0254-01-run3.log` (`baseline-first`):

```text
=== RUN run3 order=baseline-first dom0_boot_id=a86323ee-65af-43c2-a379-101e43751b06 ksm=0 xenstored_pid=670 initial_nodes=20 ===
[baseline] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=960 unique_ht_hash=960 matches_target=False
[baseline] [2026-12-22 17:00:23] READER bench tag=baseline nreads=10000 probe_us=221155 probe_ns=22115 ok_probe=10000 ctrl_us=224835 ctrl_ns=22483 ok_ctrl=10000 miss_us=224014 miss_ns=22401 ok_miss=10000 xenstored_cpu_us=619186
[baseline] DOM0_XS_READ nreads=5000 target_us=204518 target_ns=40903 target_cpu_ns=25432 ok_target=5000 ctrl_us=203901 ctrl_ns=40780 ctrl_cpu_ns=25246 ok_ctrl=5000
[baseline] [2026-12-22 17:00:23] WRITER self_read mode=baseline nreads=2000 enoent=2000 other=0 elapsed_us=111909 ns_per_read=55954 xenstored_cpu_us=107863
[baseline] CHECK_STORE wall_us=12347 cpu_us=9550 journal_us=9383
  J1: 2026-12-22T17:00:23.853743+00:00 xen44 xenstored[670]: Checking store ...
  J2: 2026-12-22T17:00:23.863126+00:00 xen44 xenstored[670]: Checking store complete.
[baseline] [2026-12-22 17:00:23] WRITER rm_tree mode=baseline ok=1 elapsed_us=12420 xenstored_cpu_us=12751
[collide] store_total_nodes=1140 doma_leaves=960 leaf_lens=[1854] unique_djb2=1 unique_ht_hash=1 matches_target=True
[collide] [2026-12-22 17:00:25] READER bench tag=collide nreads=10000 probe_us=292934 probe_ns=29293 ok_probe=10000 ctrl_us=234807 ctrl_ns=23480 ok_ctrl=10000 miss_us=287173 miss_ns=28717 ok_miss=10000 xenstored_cpu_us=750753
[collide] DOM0_XS_READ nreads=5000 target_us=221738 target_ns=44347 target_cpu_ns=33003 ok_target=5000 ctrl_us=202188 ctrl_ns=40437 ctrl_cpu_ns=29092 ok_ctrl=5000
[collide] [2026-12-22 17:00:25] WRITER self_read mode=collide nreads=2000 enoent=2000 other=0 elapsed_us=286469 ns_per_read=143234 xenstored_cpu_us=247190
[collide] CHECK_STORE wall_us=75415 cpu_us=69952 journal_us=69783
  J1: 2026-12-22T17:00:26.013883+00:00 xen44 xenstored[670]: Checking store ...
  J2: 2026-12-22T17:00:26.083666+00:00 xen44 xenstored[670]: Checking store complete.
[collide] [2026-12-22 17:00:26] WRITER rm_tree mode=collide ok=1 elapsed_us=37922 xenstored_cpu_us=37987
```

## Normal-use check

On the same `XL-034N-r44` VM after the three runs (`logs/x44-0254-01-normal-and-env.log`), both a normal PV64 XTF domain (`test-pv64-example`) and normal dom0 XenStore write/read/remove/check operations succeeded cleanly, and throughout all three runs `domB`'s untargeted path `/local/domain/1/data/ctrl` returned `10000/10000` `ctrl_ok` replies at normal ~21–24 µs/read latency:

```text
[2026-12-22 17:00:27] Environment: PV 64bit (Long mode 4 levels)
[2026-12-22 17:00:27] Hello World
[2026-12-22 17:00:27] Test result: SUCCESS

Combined test results:
test-pv64-example                        SUCCESS
=== normal-use xenstore check ===
ok_val
OK
```

## Evidence tier

Live pre-fix observation on Qubes-patched `r44` Xen 4.22.0 / C `xenstored` with default quotas inside a KSM-free throwaway nested `xenlab` VM (`ksm/run = 0` on both `aws` and dom0, `mem-merge=off`), reproduced across 3 independent fresh-boot runs (covering both `baseline-first` and `collide-first` orderings) with identical-length non-colliding baseline controls and passing normal-use checks. No fix was written or tested in this lane.
