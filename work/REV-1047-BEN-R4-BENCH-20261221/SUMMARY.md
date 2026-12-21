# Lane Summary: `REV-1047-BEN-R4-BENCH-20261221`

Benchmark and technical-verification lane answering `@ben-grande`'s three questions on `QubesOS/qubes-core-admin#1047#issuecomment-7868177828` (19 Dec 2026). No GitHub reply, PR body, commit, or proof README was drafted; no repo was pushed or posted to.

## Steps Performed

1. **R3 Method & Raw-Timeline Audit:** Inspected `REV-1047-BEN-R3-20261219/method/attach3.py` and reconstructed per-probe cumulative timelines from `results/results/attach-{main,pr}-{a,b}.json`. Confirmed R3 already used a concurrent `qvm-ls --raw-list` loop thread, but pooled `attach` and `detach` into one bucket without timestamps; the 2.0–3.3 s spikes occurred only during `qvm-block detach` (`detachDevice()`), whereas `#1047` already cut the `attach` stall from ~2.0 s to 0.30–0.64 s.
2. **Code Inspection (`virt_mode`, device listings, attach/detach):** Audited `qubes/ext/block.py`, `qubes/ext/pci.py`, `qubes/vm/qubesvm.py`, `qubes/vm/adminvm.py`, `qubes/devices.py`, `qubes/api/admin.py`, `qubesadmin/devices.py`, `qubesadmin/tools/qvm_device.py`, `qubesadmin/tools/qvm_ls.py`, and `qubesusbproxy/core3ext.py` on `main` (`fb2b66d8`), `#1047` (`6685ba96`), and open perf PRs `#1046`, `#1049`, `#1050`, `#1051`, `client#541`. Confirmed `virt_mode` is never checked on block/PCI listings or block attach/detach.
3. **RPM Builds (Fedora 41 container on `aws`):** Built 5 RPM sets (`r4main`, `r4pr1047`, `r4armc`, `r4cmain`, `r4c541`); verified all open perf PRs (`#1046`, `#1049`, `#1050`, `#1051`, `client#541`) merge cleanly with zero conflicts.
4. **Live KSM-Free Qubes OS 4.4.1 Overlay (`r1047r4` on `aws`, 32 GiB, `mem-merge=off`, host KSM=0, dom0 KSM=0):**
   - **PVH-heavy scaling (8, 10, 20, 30 running qubes; 2 HVM + 5/7/17/27 PVH + 1 AdminVM + 1 paused PVH `disp1280`, 38 defined, 50 USB storage block devices, 23 PCI devices):** Alternating `main`/`#1047`/`main`/`#1047` (20 cold, 40 warm, 42 restarts per arm per level; 100% output parity). Warm `qvm-block ls` at 30 qubes: `main` 2938 ms vs `#1047` 369 ms (8.0x faster); warm `qvm-pci ls`: 1003 vs 761 ms; `qubesd` restart: 1229 vs 738 ms.
   - **Concurrent Method-2 benchmarks across Arms A–D (30 running PVH-heavy qubes, 2 interleaved rounds, fresh frontends <=3 cycles each, 0 errors):** Both Mode 2a (single-shot at +100 ms, 6/6 overlapped) and Mode 2b (tight-loop with exact interval overlap) for `qvm-ls` default and `qvm-ls --raw-list`, separating `attach` and `detach`. Mode 2a concurrent `qvm-ls` during attach dropped from 847 ms (Arm A) to 213 ms (Arm B), 199 ms (Arm C), 200 ms (Arm D); during detach from 918 ms to 235 / 223 / 245 ms.
   - **`qubesd` In-Process Timing Profile (Arms A, B, D):** Captured exact RPC, `libvirt.virDomain.{XMLDesc,attachDevice,detachDevice}`, `BlockDeviceExtension`, and asyncio `LOOP_STALL` timings. Proved `XMLDesc` drops 1514 -> 64 (attach) and 1504 -> 33 (detach), `Available` drops 748–870 -> 47–88 ms, `admin.deviceclass.List` drops 7.0 -> 0.1–0.2 ms under `#1050`, `admin.vm.List` takes 1.2–3.0 ms, and remaining stalls come from `DeviceCollection.__getitem__` calling un-filtered `Available` plus synchronous `libvirt` `attachDevice()` (~43–62 ms) and `detachDevice()` (~72–132 ms idle; multi-second if guest is starved).
   - **Controlled 3-Scene HVM-vs-PVH Mechanism Check + Arm A/B/C Restart Benchmark:** Back-to-back at 30 running qubes on the same boot (`pvh27_hvm2` vs `pvh17_hvm12_booted` vs `pvh17_hvm12_noos`): proved real booted idle HVM overhead is modest (+7.5% `main` / +5.4% `#1047` warm `qvm-block ls`, `XMLDesc` 0.233 vs 0.261 ms, 116% vs 124% total guest CPU), whereas 10 OS-less SeaBIOS HVMs (R3 style) burned 14–15% CPU each (324% total guest CPU), explaining R3's 7724 / 944 ms scaling and 2.0–3.3 s detach stalls. `qubesd` restart at 30 PVH-heavy qubes (n=8): Arm A 1346 ms -> Arm B 778 ms -> Arm C 658 ms (-119 ms from `#1046`/`#1049`/`#1050`/`#1051`).
5. **Cleanup Verification:** Restored stock RPMs in dom0 (`rpm -V` clean aside from `.M /var/run/qubes`), shut down `r1047r4`, verified QEMU PID `1366257` exited, deleted `/srv/e2e/r1047r4/`, removed `BACKING-IN-USE-REV-1047-BEN-R4.txt`, removed `work/` build scratch, and verified `/srv/e2e/p855/vm/p855.qcow2` untouched (`size=20840054784`, `mtime=1797532127`) and host KSM=0.

## Models Used (from session transcript)

- **Code inspection, R3 audit, benchmark harness authoring, RPM builds, live Qubes OS benchmarks, `qubesd` profiling, analysis, and internal technical records (`FACTS-1047-BEN-R4.md`, `SUMMARY.md`, `STATUS`):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`) — 100% of assistant turns in session `01a298bd-6521-7b26-90d0-891449a01730` (zero refusal fallbacks, zero subagents).
- **Submitted code / public prose written by this lane:** none (benchmark and technical facts lane only; ready for a Claude writer lane to draft the GitHub reply and proof README).

## Key Files in `R/REV-1047-BEN-R4-BENCH-20261221/`

- `FACTS-1047-BEN-R4.md` — Verified answers to all 3 of Ben's questions, full tables, `qubesd` stall breakdown, and `#9902` recommendation.
- `raw/` — All benchmark scripts, raw JSON/JSONL/txt samples, `SWAP.log`, `dom0-final-rpms.txt`, `ksm-and-host.txt`, `rpms-SHA256SUMS.txt`, `git-log-*`, `git-diff-stat-*`.
- `SUMMARY.md` — This summary and model disclosure.
- `STATUS` — Final one-line completion status.
