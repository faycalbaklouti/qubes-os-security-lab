# Technical Facts: `QubesOS/qubes-core-admin#1047` — Follow-up Benchmarks for `@ben-grande` (R4)

Answers to `@ben-grande`'s three questions in `QubesOS/qubes-core-admin#1047#issuecomment-7868177828` (19 Dec 2026), measured live on a KSM-free nested Qubes OS 4.4.1 (Rdevel) overlay on 21 Dec 2026.

## 0. Environment, Versions, KSM State, and Tested Stacks

- **Lab host:** `aws` (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), host KSM **off** (`/sys/kernel/mm/ksm/run == 0`, verified before boot and after cleanup).
- **Nested VM:** copy-on-write overlay `/srv/e2e/r1047r4/vm/r1047r4.qcow2` backed read-only by `/srv/e2e/p855/vm/p855.qcow2` (`size=20840054784`, `mtime=1797532127`, verified untouched after cleanup). Launched with QEMU `-machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 8 -m 32768`, `LAB_SPARE_NIC=1 LAB_EXTRA_PCI=1`.
- **Dom0 state:** `boot_id=5220dddf-0b3b-4e7d-8edf-50338352c7a9`, dom0 KSM **off** (`/sys/kernel/mm/ksm/run == 0`), `/sys/hypervisor/guest_type == PV`.
- **Stock packages in `p855.qcow2`:**
  - `qubes-core-dom0-4.4.1-1.99.fc41.noarch`
  - `qubes-core-admin-client-4.4.3-1.68.fc41.noarch` (includes `PR #445` `VMCollection` refactor merged 17 Dec; does **not** include `#544`–`#548` merged 19 Dec)
  - `python3-qubesadmin-4.4.3-1.68.fc41.noarch`
  - `xen-hypervisor-4.22.0-1.18.fc41.x86_64`, `libvirt-daemon-12.8.0-2.6.fc41.x86_64`, `qubes-usb-proxy-dom0-4.3.8-1.14.fc41.noarch`
- **Devices in benchmark scene:** 50 USB storage block devices hot-plugged into the emulated xHCI passed through to `sys-usb` (`sys-usb:sda`..`sdax`; 3 attached to `e2e-p855-f1`..`f3`, `sys-usb:sdd` used for attach/detach tests), 23 PCI devices on dom0 (`dom0:00_00.0`..`00_14.0`, with `00_03.0` attached to `sys-net` and `00_04.0` to `sys-usb`), 0 USB devices listed by `qvm-usb ls`. (Note: `bench3.py` and `bench_pvh_listings.py` logged `block_devices=49` and `pci_devices=22` because `qvm-block ls`/`qvm-pci ls` omit headers on non-TTY stdout and `tail -n +2` dropped the first device line; `wc -l` on the saved `.block.txt`/`.pci.txt` outputs confirms 50 block and 23 PCI devices.)
- **Built Fedora 41 RPM stacks tested:**
  - **Arm A (`main` + stock client):** `qubes-core-dom0-4.4.1-1.r4main.fc41.noarch` from `QubesOS/qubes-core-admin:main` (`fb2b66d8a11b8d11ded97decce978ce9b18c6f28`) + stock `qubes-core-admin-client-4.4.3-1.68` / `python3-qubesadmin-4.4.3-1.68`.
  - **Arm B (`#1047` alone + stock client):** `qubes-core-dom0-4.4.1-1.r4pr1047.fc41.noarch` from `QubesOS/qubes-core-admin#1047` (`6685ba96df75cace62985e5423e9776afae5fb75`) + stock client `4.4.3-1.68`.
  - **Arm C (`#1047` + all 4 open `qubes-core-admin` perf PRs + stock client):** `qubes-core-dom0-4.4.1-1.r4armc.fc41.noarch` (`4ac6a5530c04eb23298b7e4c4146e29d778979ad`), merging cleanly with zero conflicts onto `#1047` (`6685ba96`):
    - `#1046` (`f191e17f304bcb18e9dd80d31a338938b06d11e4`, Look up qubes by name without sorting them)
    - `#1049` (`0056e867ac50e7d2eec6ba81f5a6f47fed104455`, Check for netvm loops by walking up the netvm chain)
    - `#1050` (`0c4f844373459615b584fcb4aa87de0a81d5d185`, Read each entry point group once)
    - `#1051` (`2acbbdfb866d2ec8d322100217bc3f74f3ddf635`, Sort qubes by a key instead of comparisons)
  - **Arm D (Arm C + `qubes-core-admin-client` `main` + `#541`):** `qubes-core-dom0-4.4.1-1.r4armc` + `qubes-core-admin-client-4.4.3-1.r4c541` / `python3-qubesadmin-4.4.3-1.r4c541` (`02fced5e4ceb1aac63f21a73b8dc3e4563d403f3`: `origin/main` `eef200fd55e283319fbf12487c74e1ef2492de31` [includes merged `#544`–`#548`] merged cleanly with `#541` `94172ed20fee42a4fb9a259cd33b3318a4d65013`, Fill empty power state caches from `admin.vm.List`).

---

## 1. Question 1: PVH vs HVM up to 30 Running Qubes (`virt_mode` Validation)

### 1.1 Code Audit (`main` `fb2b66d8` and `#1047` `6685ba96`)

`virt_mode` validation does **not** run on `qvm-block ls`, `qvm-pci ls`, `qvm-block attach`/`detach`, or `qvm-ls` on either `main` or `#1047`:

- `qubes/ext/block.py`: zero references to `virt_mode` on both `main` and `#1047`. `get_device_attachments()` and `BlockDevice.attachment` iterate over every running non-`RemoteVM` domain and call `vm.libvirt_domain.XMLDesc()` regardless of `virt_mode`.
- `qubes/ext/pci.py`:
  - `on_device_list_pci()` and `on_device_list_attached()` have **zero** `virt_mode` checks on `main` and `#1047` (the PVH skip from `#855` was intentionally dropped in `#1047` because `virt_mode` reflects configured mode, not running mode).
  - The only `virt_mode` check in `qubes/ext/pci.py` is `on_device_pre_attached_pci()` line 457 (`if vm.virt_mode == "pvh": raise QubesException(...)`), which runs only on PCI attach.
- `qubes/vm/qubesvm.py`: `virt_mode` is checked only in `_setter_virt_mode` (line 177), `_default_virt_mode` (line 261), `memory` default (line 869), `stubdom_xid` (line 1135), `start()` IOMMU/stubdom-qrexec paths (lines 1660, 1714), `is_memory_balancing_possible` (line 2412), `kernel_path` / `is_kernel_from_vm` / `use_memory_hotplug` / `get_boot_mem` (lines 2434–2529). None of these execute during block/PCI listings or block attach/detach.
- `qubes/vm/adminvm.py` (`#1047` adds read-only `AdminVM.virt_mode`): reads `/sys/hypervisor/guest_type` once per `qubesd` process and caches it; not called by block/PCI listing or `qvm-ls` default/raw-list.
- `qubesusbproxy/core3ext.py` (in `qubes-app-linux-usb-proxy`): checks `vm.virt_mode == "hvm"` once on `device-pre-attach:usb` (line 695) to detect `stubdom-qrexec` (an in-memory property read).

### 1.2 Live PVH-Heavy Benchmark (8, 10, 20, 30 Running Qubes) vs R3 HVM-Heavy

**PVH-heavy scene setup (`run_pvh.sh` + `bench_pvh_listings.py`):**
- Total defined qubes at every level: **38** (base 16 + 22 extra `e2e-r4-p01`..`p22` PVH `AppVM`s on `fedora-44-xfce`, `virt_mode=pvh`, `memory=300`, `maxmem=0`, `vcpus=1`, `netvm=`, `guivm=`, `audiovm=`).
- Plus **1 paused** preloaded PVH disposable (`disp1280`, counted in `libvirt_active` and `xl list`, not in `qvm-ls --running`).
- Exact running counts (`qvm-ls --running`, dom0 included):
  - **8 running:** 2 HVM (`sys-net`, `sys-usb`), **5 PVH** (`sys-firewall`, `e2e-p855-f1`..`f4`), 0 PV, 1 AdminVM (`dom0`); `xen_domains=11` (+2 `-dm` stubdoms + 1 paused `disp1280`), `libvirt_active=9`.
  - **10 running:** 2 HVM, **7 PVH**, 0 PV, 1 AdminVM; `xen_domains=13`, `libvirt_active=11`.
  - **20 running:** 2 HVM, **17 PVH**, 0 PV, 1 AdminVM; `xen_domains=23`, `libvirt_active=21`.
  - **30 running:** 2 HVM, **27 PVH**, 0 PV, 1 AdminVM; `xen_domains=33`, `libvirt_active=31`, `free_memory=14575 MiB`.
- By contrast, R3's HVM-heavy scene at 30 running had **24 HVM** (`sys-net`, `sys-usb`, plus 22 OS-less `StandaloneVM`s `e2e-r3-t01`..`t22` sitting at SeaBIOS firmware screen), **5 PVH**, 1 AdminVM, and **55 Xen domains** (24 `-dm` stubdoms + `disp1280`).
- Alternating arms per level: `main-a`, `pr-a`, `main-b`, `pr-b`; 10 cold ("creating cache", 5 s settle after `qubesd` restart) + 20 warm ("with cache") per block = **20 cold, 40 warm listings, and 42 restarts per arm per level**.
- **Output parity:** All 16 `.block.txt` and all 16 `.pci.txt` outputs across every level and arm matched `main-a` byte-for-byte (`ALL_PARITY_SAME: True`).

**Table 1 — PVH-heavy live listing times (R4, 2 HVM + 5/7/17/27 PVH + 1 AdminVM) vs R3 HVM-heavy (median, min-max in ms):**

| Running | Listing | R4 PVH `main` cold | R4 PVH `main` warm | R4 PVH `#1047` cold | R4 PVH `#1047` warm | R3 HVM `main` warm | R3 HVM `#1047` warm |
|---:|---|---:|---:|---:|---:|---:|---:|
| 8 | `qvm-block ls` | 2226 (2131–2261) | 2213 (2117–2281) | 371 (358–401) | 352 (337–371) | 1940 (1862–2549) | 347 (332–368) |
| 8 | `qvm-pci ls` | 994 (961–1069) | 966 (947–1001) | 827 (793–857) | 770 (742–817) | 991 (960–1124) | 772 (732–875) |
| 10 | `qvm-block ls` | 2349 (2255–2413) | 2328 (2267–2448) | 375 (354–467) | 364 (340–406) | 2047 (1955–2135) | 349 (327–380) |
| 10 | `qvm-pci ls` | 995 (959–1023) | 975 (945–1030) | 824 (793–883) | 776 (747–811) | 968 (929–1118) | 754 (736–852) |
| 20 | `qvm-block ls` | 2675 (2540–3274) | 2605 (2531–3493) | 390 (363–483) | 368 (348–387) | 3641 (3517–3835) | 492 (437–522) |
| 20 | `qvm-pci ls` | 1015 (972–1315) | 991 (959–1035) | 830 (818–871) | 763 (739–800) | 1106 (1057–1138) | 813 (785–834) |
| 30 | `qvm-block ls` | 2898 (2800–3017) | 2938 (2804–5539) | 402 (381–647) | 369 (353–393) | 7724 (6952–7925) | 944 (688–1060) |
| 30 | `qvm-pci ls` | 1007 (987–1164) | 1003 (972–1364) | 852 (802–881) | 761 (732–792) | 1400 (1328–1461) | 880 (848–901) |

**Table 2 — `qubesd` restart time until Admin API answers (n=42 per arm per level, median, min-max in ms):**

| Running | R4 PVH `main` | R4 PVH `#1047` | R3 HVM `main` | R3 HVM `#1047` |
|---:|---:|---:|---:|---:|
| 8 | 1085 (1046–1203) | 721 (675–762) | 1025 (983–1183) | 724 (680–846) |
| 10 | 1110 (1067–1160) | 728 (701–789) | 1044 (999–1143) | 706 (663–740) |
| 20 | 1187 (1122–1764) | 741 (708–778) | 1430 (1349–1558) | 809 (768–847) |
| 30 | 1229 (1181–1517) | 738 (708–983) | 2263 (1957–2388) | 963 (904–1022) |

### 1.3 Why Timings Changed So Drastically: Controlled 3-Scene Mechanism Check (`check_hvm_mechanism.sh`)

Although R4 PVH-heavy was **2.6x faster** than R3 HVM-heavy at 30 running qubes (`main` warm `qvm-block ls`: 2938 ms vs 7724 ms; `#1047`: 369 ms vs 944 ms), **that difference is NOT caused by `virt_mode` validation**. To separate genuine HVM overhead (stubdomains + HVM domain XML) from R3's OS-less SeaBIOS HVMs, we measured three 30-running-qube scenes back-to-back on the exact same dom0 boot (`raw/hvm_mech/*.json`, 10 warm listings + 10 s `xl list` CPU delta + `XMLDesc()` microbenchmark + 2-cycle concurrent attach/detach per arm):

| 30-qube scene (same dom0 boot) | Running mix | Xen domains | Total guest CPU% (10s `xl list`) | `XMLDesc` median (PVH / HVM) | `main` warm `qvm-block ls` | `#1047` warm `qvm-block ls` | `main` warm `qvm-pci ls` | `#1047` warm `qvm-pci ls` |
|---|---|---:|---:|---|---:|---:|---:|---:|
| **`pvh27_hvm2`** | 2 HVM, 27 PVH, 1 dom0 | 33 | **116.0%** (~3% per idle PVH) | 0.227 / 0.254 ms (2508 / 2765 B) | 2963 (2873–3136) | 392 (377–413) | 1060 (994–1102) | 786 (771–829) |
| **`pvh17_hvm12_booted`** | 12 booted idle HVM, 17 PVH, 1 dom0 | 43 | **124.0%** (~3–4% per booted idle HVM) | 0.233 / 0.261 ms (2508 / 2668 B) | 3187 (3138–4919) | 413 (388–428) | 1411 (1081–1540) | 910 (828–993) |
| **`pvh17_hvm12_noos`** | 2 sys HVM + 10 OS-less SeaBIOS HVM (R3 style), 17 PVH, 1 dom0 | 43 | **324.0%** (**14–15% CPU** per OS-less HVM) | 0.233 / 0.252 ms (2508 / 2117 B) | 4165 (3870–4341) | 501 (459–631) | 1070 (1028–1141) | 753 (722–827) |

**Conclusion for Question 1:**
1. **`virt_mode` validation plays zero role** on listings or block attach/detach.
2. **Real booted idle HVM vs PVH overhead is modest:** swapping 10 idle PVH AppVMs for 10 real booted idle HVM AppVMs (adding 10 `-dm` stubdomains, 33 -> 43 Xen domains) increases `XMLDesc()` per VM by only ~0.03 ms (0.233 -> 0.261 ms) and warm `qvm-block ls` by only **+7.5%** on `main` (2963 -> 3187 ms) and **+5.4%** on `#1047` (392 -> 413 ms). (`qvm-pci ls` rose more on `pvh17_hvm12_booted` — 1060 -> 1411 ms `main`, 786 -> 910 ms `#1047` — likely because 10 freshly booted Fedora HVMs were still finishing early boot/meminfo activity; `pvh17_hvm12_noos` had the same 43 Xen domains and 1070 / 753 ms `qvm-pci ls`.)
3. **The drastic R3 jump at 20–30 running qubes was primarily a lab artifact of OS-less HVMs burning CPU at the firmware screen:** each OS-less SeaBIOS HVM burned **14–15% CPU continuously** (~5x an idle booted HVM or PVH). With 10 of them, guest CPU jumped from 124% to 324% and `qvm-block ls` jumped to 4165 / 501 ms; in R3, **22** of them competed for the nested VM's 8 vCPUs, slowing `main` to 7724 ms, `#1047` to 944 ms, and `detachDevice()` on the CPU-starved frontend to 2.0–3.3 s.
4. **On realistic idle PVH-heavy workloads (30 running qubes), `#1047` scales virtually flat:** from 8 to 30 running qubes, warm `qvm-block ls` grows from 2213 -> 2938 ms on `main` (+725 ms), vs **352 -> 369 ms** on `#1047` (+17 ms, **8.0x faster** at 30 qubes); warm `qvm-pci ls` stays flat at **770 -> 761 ms** (`main` 966 -> 1003 ms); `qubesd` restart stays flat at **721 -> 738 ms** (`main` 1085 -> 1229 ms).

---

## 2. Question 2: Exact 19 Dec `qvm-ls` Method, Concurrent Method-2 Benchmarks, `qubesd` Breakdown, and `#9902`

### 2.1 Exact Method Used on 19 Dec (R3 `attach3.py`)

The 19 Dec 3.2 s `qvm-ls` figure (**3334.9 ms `main` / 3209.2 ms `#1047`**) was **already measured concurrently** (closer to Ben's Method 2, not sequential), using `REV-1047-BEN-R3-20261219/method/attach3.py` (copied in `proof-for-publish/QubesOS__qubes-core-admin__1047-first-listing/method/attach3.py`):

- Lines 26–36: a background thread (`Prober`) ran `subprocess.run(["qvm-ls", "--raw-list"])` continuously back-to-back while the main thread slept 10 s (`phase = "idle"`), then set `probe.phase = "block"` and executed 3 cycles of `qvm-block attach e2e-p855-f4 sys-usb:sdd` followed by `qvm-block detach e2e-p855-f4 sys-usb:sdd` with `time.sleep(5)` between every op (lines 60–75; repeated twice per arm across `attach-main-a`, `attach-pr-a`, `attach-main-b`, `attach-pr-b`, total 6 cycles per build, starting `e2e-p855-f4` fresh per block).
- **What R3's summary obscured:** `attach3.py` did **not** record timestamps or separate `attach` from `detach`; it pooled all ~240 probes from the entire attach+detach+sleep window into one `probe["block"]` list and reported only the single overall `max`.
- **Reconstructed timeline from R3's raw `attach-*.json` arrays** (summing sequential probe durations from `t=0` at start of `phase="block"`):
  - **`attach-main-a` (`ops`: attach `[2543.2, 2397.9, 2463.8]`, detach `[4228.7, 4084.0, 5326.2]` ms):**
    - Attach 1 (`t=0..2.54s`): `probe[1]=1991.2 ms` (`Available` listing), `probe[2]=524.9 ms` (`attachDevice`).
    - Detach 1 (`t=7.54..11.77s`): `probe[41]=2012.4 ms` (`Available`), `probe[42]=2203.9 ms` (`detachDevice`).
    - Attach 2: `probe[81]=1942.3 ms`, `probe[82]=405.7 ms`. Detach 2: `probe[121]=1973.2 ms`, `probe[122]=2131.6 ms`.
    - Attach 3: `probe[161]=1891.1 ms`, `probe[162]=433.6 ms`. Detach 3: `probe[201]=1958.2 ms`, **`probe[202]=3334.9 ms`** (`detachDevice`).
  - **`attach-pr-a` (`ops`: attach `[857.4, 605.9, 649.3]`, detach `[2313.3, 2892.6, 3540.1]` ms):**
    - Attach 1: `probe[1]=244.4 ms`, `probe[2]=557.6 ms`.
    - Detach 1: `probe[41]=277.2 ms`, **`probe[42]=2007.0 ms`** (`detachDevice`).
    - Attach 2: `probe[81]=267.4 ms`, `probe[82]=299.6 ms`. Detach 2: `probe[122]=2598.3 ms` (`detachDevice`).
    - Attach 3: `probe[161]=217.7 ms`, `probe[162]=340.3 ms`. Detach 3: `probe[200]=283.7 ms`, **`probe[201]=3209.2 ms`** (`detachDevice`).
  - **`attach-pr-b` (`ops`: attach `[934.4, 658.1, 832.2]`, detach `[2401.7, 1701.4, 3450.0]` ms):**
    - Attach 1–3 peaks: `637.6 ms`, `374.1 ms`, `545.2 ms`.
    - Detach 1–3 peaks: `2117.5 ms`, `1382.0 ms`, **`3140.3 ms`**.
  - **Key finding from R3 raw data:** Even in R3's CPU-starved HVM-heavy lab, `#1047` **already** cut the concurrent `qvm-ls --raw-list` stall during `qvm-block attach` from **1.89–2.02 s** down to **0.30–0.64 s**, and cut the first stall of `qvm-block detach` (`Available`) from **~2.0 s** down to **0.20–0.29 s**. The **2.0–3.3 s** spike on both builds came solely from synchronous `libvirt_domain.detachDevice()` waiting on the CPU-starved guest during `detach`.

### 2.2 Live Concurrent Method-2 Benchmarks Across Arms A–D (30 Running PVH-Heavy Qubes)

Measured on the 30-running PVH-heavy scene (`2 HVM + 27 PVH + 1 AdminVM`, 50 USB storage block devices on `sys-usb`, `run_concurrent.sh` + `bench_concurrent_m2.py`), two interleaved rounds (`armA-1..armD-1`, reboot frontends, `armA-2..armD-2`; max 3 attach/detach cycles per frontend boot; 0 errors).

Both Ben's single-shot Method 2a (Shell 2 launches `qvm-ls` / `qvm-ls --raw-list` 100 ms after Shell 1 launches `qvm-block attach`/`detach`, **6/6 overlapped** on every arm and op) and tight-loop Method 2b (Shell 2 calls `qvm-ls` / `qvm-ls --raw-list` back-to-back with exact monotonic interval overlap classification) were measured, **separating `attach` from `detach`** (n=6 cycles per mode per `qvm-ls` variant per arm = 24 cycles/arm):

**Table 3 — Idle baselines on 30 running PVH-heavy qubes (n=12 per arm, median, min-max in ms):**

| Metric | Arm A (`main` + stock cli) | Arm B (`#1047` + stock cli) | Arm C (`#1047` + `#1046/#1049/#1050/#1051`) | Arm D (Arm C + cli `main` + `#541`) |
|---|---:|---:|---:|---:|
| `qvm-ls` (default) | 156.5 (149.6–164.2) | 163.2 (152.1–171.1) | 171.6 (154.0–183.2) | 157.1 (148.6–165.7) |
| `qvm-ls --raw-list` | 116.2 (108.5–122.5) | 119.3 (109.7–125.4) | 120.9 (112.2–140.3) | 117.3 (114.6–123.5) |
| `qvm-block ls` (warm) | 2951.3 (2809.8–3103.4) | 400.1 (378.1–408.6) | 376.2 (361.9–424.5) | 389.5 (377.1–420.3) |
| `qvm-pci ls` (warm) | 987.4 (964.7–1006.8) | 778.6 (760.1–811.9) | 766.7 (741.2–794.7) | 769.7 (757.4–790.5) |
| `qubesd` restart (n=8, separate check) | 1345.9 (1242.0–1707.5) | 777.5 (731.0–800.0) | 658.2 (637.7–694.2) | *(same dom0 as Arm C)* |

**Table 4 — Mode 2a (Ben's preferred single-shot: Shell 2 fires `qvm-ls` at +100 ms after Shell 1 starts op; n=6 per op per arm, 6/6 overlapped, median, min-max in ms):**

| Command / Phase | Arm A (`main`) | Arm B (`#1047`) | Arm C (`#1047` + admin perf PRs) | Arm D (Arm C + cli `main` + `#541`) |
|---|---:|---:|---:|---:|
| **`qvm-block attach`** (with `qvm-ls`) | 899.5 (866.0–2625.0) | 255.3 (245.5–461.1) | 244.3 (230.7–256.4) | 248.3 (240.9–256.7) |
| **Concurrent `qvm-ls` during attach** | **847.2 (816.0–2583.8)** | **212.6 (196.1–416.5)** | **199.1 (185.1–215.2)** | **199.7 (191.0–223.4)** |
| **`qvm-block detach`** (with `qvm-ls`) | 977.0 (892.8–2720.7) | 291.4 (272.4–600.5) | 284.4 (255.7–313.3) | 300.1 (264.3–316.7) |
| **Concurrent `qvm-ls` during detach** | **918.3 (837.1–2686.8)** | **234.8 (217.7–561.7)** | **223.4 (196.3–256.8)** | **244.8 (204.0–262.2)** |
| **`qvm-block attach`** (with `--raw-list`) | 885.9 (850.6–954.6) | 251.1 (236.3–307.0) | 249.2 (226.2–259.1) | 254.4 (226.4–282.8) |
| **Concurrent `qvm-ls --raw-list` during attach** | **723.2 (681.8–787.2)** | **153.1 (138.1–214.8)** | **149.3 (128.2–162.2)** | **157.1 (125.9–184.8)** |
| **`qvm-block detach`** (with `--raw-list`) | 908.6 (882.4–1066.2) | 283.8 (260.9–411.8) | 291.5 (259.9–315.6) | 275.8 (258.9–322.8) |
| **Concurrent `qvm-ls --raw-list` during detach** | **723.7 (699.1–835.1)** | **186.1 (165.6–316.6)** | **193.8 (161.1–222.0)** | **178.1 (161.7–222.5)** |

**Table 5 — Mode 2b (Tight-loop concurrent `qvm-ls` throughout attach/detach; peak overlapping `qvm-ls` per op, n=6 ops per arm, median, min-max in ms):**

| Metric | Arm A (`main`) | Arm B (`#1047`) | Arm C (`#1047` + admin perf PRs) | Arm D (Arm C + cli `main` + `#541`) |
|---|---:|---:|---:|---:|
| Idle `qvm-ls` (loop baseline) | 160.2 (148.3–201.3) | 156.1 (148.6–171.4) | 159.2 (149.8–183.8) | 158.0 (146.2–244.8) |
| **Peak `qvm-ls` per attach** | **923.5 (828.1–1213.1)** | **269.0 (167.9–283.3)** | **261.0 (184.9–284.0)** | **291.4 (193.3–337.4)** |
| **Peak `qvm-ls` per detach** | **957.8 (883.4–1187.8)** | **303.8 (228.8–439.5)** | **286.3 (234.4–305.6)** | **267.2 (205.8–452.1)** |
| Idle `qvm-ls --raw-list` (loop baseline) | 120.5 (109.1–153.6) | 113.8 (107.7–126.1) | 113.6 (107.4–124.9) | 116.5 (108.9–173.0) |
| **Peak `qvm-ls --raw-list` per attach** | **934.1 (688.7–1269.6)** | **162.0 (149.9–181.3)** | **127.5 (117.6–165.2)** | **152.4 (134.4–340.3)** |
| **Peak `qvm-ls --raw-list` per detach** | **839.3 (709.3–1742.0)** | **187.8 (155.9–390.6)** | **174.6 (140.6–199.2)** | **221.9 (120.7–408.4)** |

### 2.3 Exact `qubesd` Timing Breakdown During Concurrent `qvm-ls` (`profile_qubesd_concurrent.py`)

Instrumenting `qubesd` in-process (`QubesAdminAPI.execute`, `libvirt.virDomain.{XMLDesc,attachDevice,detachDevice}`, `BlockDeviceExtension`, and a 10 ms asyncio event-loop heartbeat detector logging `LOOP_STALL >= 50 ms`) on the 30-running PVH-heavy scene (`raw/profile-breakdown.txt`) accounts for 100% of the concurrent stall:

| Internal step inside `qubesd` (single-shot +100 ms `qvm-ls` / `--raw-list`) | Arm A (`main`) | Arm B (`#1047`) | Arm D (`#1047` + all perf PRs) |
|---|---:|---:|---:|
| `libvirt.XMLDesc` calls per `qvm-block attach` | **1,514** (500–532 ms) | **64** (19–23 ms) | **64** (20–24 ms) |
| `libvirt.XMLDesc` calls per `qvm-block detach` | **1,504** (472–556 ms) | **33** (12–13 ms) | **33** (12–13 ms) |
| `admin.vm.device.block.Available dest=sys-usb` (during attach / detach) | **793–834 ms** / **748–870 ms** (383–433 ms CPU) | **46.6–69.6 ms** / **54.5–87.5 ms** (26–48 ms CPU) | **49.2–49.4 ms** / **54.7–68.9 ms** (28–34 ms CPU) |
| `admin.deviceclass.List dest=dom0 arg=details` (during attach) | **7.0–7.4 ms** | **6.8–7.0 ms** | **0.1–0.2 ms** *(from `#1050`)* |
| `admin.vm.device.block.Attach` wall (`attachDevice` / CPU) | **54.5–91.7 ms** (38–62 ms / 9–17 ms CPU) | **62.4–66.0 ms** (43–46 ms / 9–15 ms CPU) | **72.7–72.9 ms** (48–50 ms / 12–17 ms CPU) |
| `admin.vm.device.block.Detach` wall (`detachDevice` / CPU) | **93.7–135.6 ms** (91–132 ms / 2–3 ms CPU) | **75.3–77.7 ms** (72–74 ms / 2.1–2.5 ms CPU) | **84.3–110.0 ms** (81–107 ms / 2.1–2.4 ms CPU) |
| `admin.vm.List` (the concurrent `qvm-ls` RPC itself) | **1.2–2.0 ms** | **1.4–2.5 ms** | **1.8–3.0 ms** |
| Largest `qubesd` asyncio `LOOP_STALL` (attach / detach) | **796–839 ms** / **749–878 ms** | **71–76 ms** / **77–94 ms** | **75 ms** / **86–112 ms** |

**What causes the remaining concurrent `qvm-ls` latency on `#1047`:**
1. **`admin.vm.List` itself is trivial (1.4–3.0 ms);** `qvm-ls` waits strictly behind `qubesd`'s single-threaded asyncio event loop while two blocking steps execute:
2. **Client-triggered full `Available` scan (~47–88 ms on `#1047`, down 12–17x from ~750–870 ms on `main`):** `qvm-block attach` and `qvm-block detach` resolve `sys-usb:sdd` in `DeviceAction.parse_qubes_app()` via `qubesadmin/devices.py:344` (`DeviceCollection.__getitem__`), which calls `admin.vm.device.block.Available` on `sys-usb` **with no `port_id` argument** — serializing all 50 block devices (31 `XMLDesc` calls + 50 QubesDB reads) just to inspect 1 port. Additionally, `on_device_pre_attached_block` calls `device.attachment` on a single `BlockDevice` created without an attachment map (`device_get(..., attachments=None)`), adding a second 31-VM `get_device_attachments()` pass (~14–15 ms) during `Attach` (total 64 `XMLDesc` calls per attach).
3. **Synchronous blocking `libvirt` calls on `qubesd`'s event loop (`qubes/ext/block.py:508,692`):** `on_device_pre_attached_block` and `on_device_pre_detached_block` are synchronous `def` handlers that call `vm.libvirt_domain.attachDevice()` (~43–62 ms) and `vm.libvirt_domain.detachDevice()` (~72–132 ms on idle PVH, with only **2–3 ms CPU** — pure blocking C wait inside libvirt/libxl for guest `xen-blkfront` teardown). Because they do not use `run_in_executor`, `qubesd` cannot accept or serve `admin.vm.List` until the libvirt call returns. Under heavy load or a slow/CPU-starved guest (as in R3), `detachDevice()` alone stalls `qubesd` for 1.4–3.3 s regardless of `#1047`.

### 2.4 Technical Recommendation on `Fixes QubesOS/qubes-issues#9902`

- **Keep `Fixes QubesOS/qubes-issues#10569`** on `"ext/block: look attachments up once per device listing"`. `#10569` is directly about `qubesd` burning 100% CPU while querying/listing many USB-backed devices on `sys-usb`, which `#1047` cuts by 8x on `qvm-block ls` (2938 -> 369 ms) and 12–17x on `admin.vm.device.block.Available` (834 -> 49 ms).
- **Recommend NOT auto-closing `#9902` from `#1047` (replace `Fixes QubesOS/qubes-issues#9902` with a non-closing reference or ask Ben to decide):**
  1. On a healthy 30-qube PVH-heavy system, `#1047` **does** eliminate ~90% of the `qvm-block attach` freeze: concurrent `qvm-ls` drops from **847 ms** (net stall +691 ms, up to 2584 ms) to **213 ms** (net stall +49 ms over 163 ms idle), and `qvm-ls --raw-list` drops from **723 ms** to **153 ms** (net stall +34 ms). So R3's 3.2 s figure was misleading — it came from `detachDevice()` under OS-less HVM CPU starvation, not from `attach` on a normal PVH-heavy system.
  2. However, two gaps remain for `#9902`: (a) `#9902` reports freezing specifically when attaching a **USB** device (`qvm-usb attach` / `qui-devices`), which could not be tested live here (`qvm-usb ls` returned 0 devices in the nested lab; note `qubesusbproxy`'s `on_device_attach_usb` is already `async` via `run_service_for_stdio`, while unbinding a USB storage device still triggers `BlockDeviceExtension.on_qdb_change` -> `qui-devices` `Available`, which `#1047` fixes); and (b) `BlockDeviceExtension` still calls `libvirt_domain.attachDevice()` and `detachDevice()` **synchronously on `qubesd`'s asyncio loop**, so whenever a guest/backend takes seconds to attach or detach a block device, GUI clients still freeze until the libvirt call finishes.
  3. Therefore, unless Ben prefers closing `#9902` as resolved for the dominant O(N*M) listing stall and tracking synchronous libvirt calls separately, dropping `Fixes` on `#9902` (keeping `Fixes` on `#10569`) is the conservative, accurate choice.

---

## 3. Question 3: Do Our Other Open Performance PRs Help Here?

All 5 open performance PRs merged cleanly with zero conflicts onto `#1047` / `qubes-core-admin-client:main`:

| PR | Scope | Measured effect in Arm C / Arm D (30 running / 38 defined PVH-heavy qubes) |
|---|---|---|
| `qubes-core-admin#1047` (Arm B) | One `get_device_attachments()` pass per block listing; PCI device & attachment caches | **Dominant win:** `qvm-block ls` 2951 -> 400 ms (-86%), `qvm-pci ls` 987 -> 779 ms (-21%), `qubesd` restart 1346 -> 778 ms (-42%), concurrent `qvm-ls` during attach 847 -> 213 ms (-75%), during detach 918 -> 235 ms (-74%). |
| `qubes-core-admin#1046`, `#1049`, `#1050`, `#1051` stacked on `#1047` (Arm C) | Unsorted name lookups (`#1046`), netvm loop walk (`#1049`), cache entry-point groups (`#1050`), sort-key (`#1051`) | **Small incremental win on concurrent ops, clear win on `qubesd` restart:** `qubesd` restart drops another **-119 ms** (778 -> **658 ms**, mainly `#1050`'s cached entry points + faster `qubes.xml` load; scales much larger at 100–300 defined qubes). Inside `qvm-block attach`, `admin.deviceclass.List` drops from **7.0 ms -> 0.1–0.2 ms** (`#1050`). Warm `qvm-block ls` drops 400 -> **376 ms** (-6%); concurrent Mode 2a `qvm-ls` during attach 213 -> **199 ms**, Mode 2b peak `--raw-list` during attach 162 -> **128 ms**. |
| `qubes-core-admin-client` `main` (`#544`–`#548`) + `#541` (Arm D) | Merged bug fixes `#544`–`#548` + `#541` (fill empty `_power_state_cache` from `admin.vm.List` for existing VM objects) | **No measurable further reduction** on one-shot `qvm-ls` or `qvm-block attach`/`detach` (Mode 2a `qvm-ls` attach 199.7 vs 199.1 ms; idle `qvm-ls` 157.1 vs 171.6 ms). Stock `4.4.3-1.68` in `p855.qcow2` already had `#445` (`VMCollection` refactor); `#541` targets *long-lived event-listening* clients (`qvm-start-daemon`, `qui-domains`) after `connection-established` / `qubesd` restart, whereas a one-shot `qvm-ls` process starts with an empty VM dict and already uses `admin.vm.List` states. |

**Bottom line for Question 3:** `#1047` delivers almost the entire speedup on block/PCI listings and concurrent `qvm-ls` during `qvm-block attach`/`detach`. The other open `qubes-core-admin` perf PRs (`#1046`, `#1049`, `#1050`, `#1051`) complement `#1047` cleanly with a further ~119 ms `qubesd` restart reduction (at 38 defined qubes) and a ~7 ms drop in `admin.deviceclass.List` (`#1050`), while `qubes-core-admin-client#541` helps long-lived daemons/widgets on reconnect rather than one-shot `qvm-ls`. None of those PRs changes the remaining ~50–110 ms synchronous `libvirt` attach/detach wait in `qubes/ext/block.py`.

---

## 4. Raw Artifacts Inventory (`R/REV-1047-BEN-R4-BENCH-20261221/raw/`)

- Scripts: `bench_pvh_listings.py`, `run_pvh.sh`, `bench_concurrent_m2.py`, `run_concurrent.sh`, `summarize_concurrent.py`, `profile_qubesd_concurrent.py`, `run_profile_qubesd.sh`, `analyze_profile.py`, `xmldesc_microbench.py`, `check_hvm_mechanism.sh`, `usb-devices.py`
- PVH-heavy scaling (8, 10, 20, 30 running): `pvh/pvh-r{8,10,20,30}-{main,pr}-{a,b}.{json,block.txt,pci.txt}`, `run_pvh.log`
- Concurrent Method-2 (Arms A–D, 2 rounds): `concurrent/arm{A,B,C,D}-{1,2}.json`, `concurrent-summary.json`, `run_concurrent.log`
- `qubesd` timing profile: `profile/qubesd-arm{A-main,B-1047,D-full}.jsonl`, `profile/client-arm{A-main,B-1047,D-full}.json`, `profile-breakdown.txt`, `run_profile_qubesd.log`, `run_profile_qubesd_v2.log`
- Controlled HVM-vs-PVH mechanism + Arm A/B/C restarts: `hvm_mech/{restart_armABC,pvh27_hvm2,pvh17_hvm12_booted,pvh17_hvm12_noos}.json`, `check_hvm_mechanism.log`, `xmldesc_pvh30.json`
- Provenance & hygiene: `git-log-r4*.txt`, `git-diff-stat-r4*.txt`, `rpms-SHA256SUMS.txt`, `rpms-SOURCE_COMMITS.txt`, `SWAP.log`, `dom0-final-rpms.txt`, `ksm-and-host.txt`
