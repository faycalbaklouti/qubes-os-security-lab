# Lane notes HW-AMD1BM-20261217
skills loaded: qubes-description-quality clear-human-communication qubes-code-quality (C0-C6 read) PROOF-RULES EXP-RULES 2026-12-17T21:10:18Z
model: anthropic/claude-opus-5-5 (PI_MODEL), lane.conf fallback ai-gateway/gemini/gemini-4-neon xhigh

## 17 Dec, progress (Claude Opus 5.5)
- amd1bm idle at start (only dom0, LOCK free, SWAP.log empty, KSM 0). Lane start logged in SWAP.log 21:18:44Z. grub.cfg sha256 28587adb...; grubenv saved_entry does not match any menuentry id, so GRUB boots entry 0 (stock).
- Approval for Xen command-line changes and reboots: orchestrator brief of this lane ("reboots and Xen command-line changes are fine"). One-shot boots via /boot/grub2/custom.cfg + grub2-reboot (recheck oneshot.sh).
- smt=off on amd1bm leaves only even pCPUs online (Pool-0: 0,2,...,14); nested probe-test used cpus="1", changed to "6" here.
- Qubes: e2e-HW-AMD1BM-20261217-rx / -tx (fedora-44-xfce, pvh, 1 vCPU, 800 MiB, maxmem 0, no netvm); policy /etc/qubes/policy.d/30-e2e-hwamd1bm.policy (e2e.HwEcho rx->tx), echo service /usr/local/etc/qubes-rpc/e2e.HwEcho in tx.
- Mistake fixed: the copied recheck scripts sourced /root/recheck/lib.sh; first setup created nothing; SWAP.log has a correction line.
- Mistake: ran the ipmitool binary (mc info, watchdog get: read-only) before its rpm -K; rpm -K afterwards: Fedora 41 key e99d6ad1 OK, binary hash = package payload.
- Lazy boot L0 (boot_id c7005865, stock cmdline, Xen 4.19.6-9, 'Support for HVM VMs' and 'PV VMs' lines without EAGER_FPU):
  - PVH qubes, recheck xin_set + xin_fast: covert 50/20/10/5 ms sleep-idle 64/62/52/17 of 64; int-idle 50/20/10/5/5 64/64/64/63/60; passive avx2 20/20, sha512 20/20, 0 FP. XCR0 0x2e7.
  - Raw domains (nested probe-test.sh on pCPU 6): PVH 528,076,980/1,113,776,320 (47.4%), PV 533,086,551/1,124,933,376 (47.4%), 110/200 windows, 19/19 slots each.
  - HVM qubes: L0 covert-50 INVALID (first qvm-run to new HVM sender took 9.7 s, sender started after the 8 s window); rerun L0b with a warm-up: covert-50 63/64, covert-20-int 64/64, passive avx2 20/20, sha512 20/20.
- BMC: IPMI 2.0 in band (/dev/ipmi0), MSI (IANA 9091) firmware 2.04; watchdog stopped, timer use BIOS FRB2. Plan: arm SMS/OS timer only at run time during the MSI-X crash run (BIOS reprograms it at POST, so it can't cover a boot hang).
- Decision: no bare-metal boot of self-built Xen images (rev538 arm): a boot hang would leave the host down with no reset path from aws2/aws (OVH API needs the workstation). Shipped 4.19.6-7 (Qubes key 7f3fada4 OK) is used for the before-fix arm.

- E1 boot 1eae1072 (21:55Z): cmdline ends spec-ctrl=eager-fpu=1; 'Support for HVM VMs: MSR_SPEC_CTRL MSR_VIRT_SPEC_CTRL RSB EAGER_FPU VERW IBPB-entry', 'Support for PV VMs: EAGER_FPU VERW'; custom.cfg removed right after boot; boot files sha256 OK.
- PCI map (sysfs): 06:00.0 enp6s0 UPLINK (public IP, default route) = dom0:00_03.3-00_00.0, never touch; 07:00.0 enp7s0 spare (link-local only, igb, MSI-X 5, FLR) = dom0:00_03.4-00_00.0; 08:00.3 xHCI with the two board hubs = dom0:00_08.1-00_00.3 (reset pm only); 08:00.4 xHCI empty = dom0:00_08.1-00_00.4; 09:00.0 USB2 xHCI empty = dom0:00_08.3-00_00.0 (reset pm bus).
- L0 XTF (upstream 453490df6f65, HVM-env tests as PVH, stub-domain HVM via plain xl failed rc 3): 127 runs: 71 SUCCESS, 27 SKIP, 1 ERROR (xsa-255 pv64: grant table v2 not offered, gnttab-v1), 28 NO_RESULT (18 pv32pae: CONFIG_PV32 unset; 7 variation tests the runner first missed; 3 xsa-472 hvm32: Viridian needs real HVM, #GP as PVH). Variation rerun: invlpg hap x3 and pv-iopl pv64 x2 SUCCESS; shadow x5 and pv32pae x2 create fails (CONFIG_SHADOW_PAGING unset, CONFIG_PV32 unset). No FAILURE, no crash.
- L0 gfn-bounds (EXP-U68 XTF test, PVH 32 MiB, real NPT, shipped 4.19.6-9): hvm64 all 5 rejected, SUCCESS; hvm32 SUCCESS; max_gpfn after 0x7fffffff for hvm32 is the same in all EXP-U68 Bochs arms (known).
- E1 xinuse (eager-fpu=1, boot 1eae1072): PVH qubes 15 runs and HVM qubes 4 runs: 0 reads with AVX state in use in every run (e.g. covert-50 0/562,473,912, switches 1314 vs 1416 lazy; sender started 1.9 s after meta, inside the window; HVM covert-50 sender at +2.4 s). Raw PVH 0/1,110,870,720, raw PV 0/1,129,290,496, 0/200 windows, slot match 10/20 (chance by construction).
- E1 cost set started 22:0xZ (nohup on amd1bm, logs/E1-cost_set.out).
- L1 boot f8bc13c0 (stock, 22:16Z): boot set done 22:2xZ (xin_set + cost set, governor restored). USB pre-check (read-only): no BMC virtual device on any bus (lsusb: only the two Genesys hubs on 08:00.3), all root ports connect_type=hotplug.
- INCIDENT ~22:28Z: during usb_check.sh (qvm-pci assign --required -o no-strict-reset=True of dom0:00_08.1-00_00.3 = xHCI 08:00.3 to e2e-...-usb, HVM, then qvm-start) the SSH session to dom0 died ("server not responding"); from 22:29Z the host doesn't answer on port 22 from aws2 or aws (connect timeout). BMC watchdog was NOT armed for this step (only planned for the MSI-X race). Waiting up to 20 min for a self-reboot (Xen panic reboots after 5 s, boot ~3 min). If it doesn't return: host needs an OVH API reboot from the workstation (ovh_srv.py reboot), which this lane can't do.
- Lesson: arm the BMC watchdog (SMS/OS, hard reset) before any step that changes device ownership on this host, not only before planned crashes.

## 17 Dec, later (Claude Opus 5.5)
- Boots after the first reset: L2 7fec2931 (stock, boot set), E2 906edb3a (eager, boot set), B7 3e58fed6 (signed 4.19.6-7 hypervisor one-shot: gfn-bounds 5/5 ALIASED, FAILURE), L3 269868f4 (stepwise xHCI: S1-S3 pass, S4 qvm-start -> host reset ~23:09:09Z), c30c87ab (I210 stale entry: run 1 invalid driver_override=pciback, run 2 reproduced dom0 masking + igb NETDEV watchdog/Reset adapter; race run 1 -> host reset ~23:19Z after >=243 toggles), 89cd1cc3 (race control BAR0 STATUS: no reset in 303 s, 4,941 toggles), H1 91e190b2 (xhci_pci blacklisted: USB qube works; race run 2 -> host reset ~23:36:40Z), final 84cbc385 (stock).
- Cost: 3 lazy (L0, L1, L2) vs 2 eager (E1, E2) boots; between-boot Welch intervals in cost.json.
- qubes-issues#8322 (open, user-reported) matches the xHCI reset pattern; non-security, not queued.
- Cleanup 23:41Z: all lane qubes, assignments, policy removed; stock cmdline, boot files sha256 OK, KSM 0, watchdog stopped.
- skills used throughout: qubes-description-quality (style-check on 5 proof READMEs: 0 failures each), clear-human-communication, qubes-code-quality (no repository code changed). No context compaction happened in this lane.

