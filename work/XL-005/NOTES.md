# XL-005 lane notes

- Task: Live lab testing of X44-0030-02, X44-0034-01, and X44-0035-01 from `R/XV-004/VERIFY.md` using the shared `xenlab` kit (`xen44`, tree `r44`, Xen 4.22.0). No fix written; no public prose, PR, issue, or mail prepared (internal wave lab record only).
- Hosts and boot_ids:
  - `aws2` (`qubes-lab-aws2`): read `/srv/lanes/xenwave/trees/r44`, `/srv/lanes/XL-005/tmp/in/VERIFY.md`, wrote test sources under `/srv/lanes/XL-005/scripts/`.
  - `aws` (`boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `0`, Intel Xeon 6975P-C with `pku`/`ospke`, `MSR_IA32_VMX_MISC = 0x0000000020000165`, bit 30 = `0`): ran 7 `xenlab` VMs and stored deliverables under `R/XL-005/`.
  - `intlab` (`boot_id 6ea1d673-64d1-486e-a85a-6f07dbeaf8c5`, KSM `0`, AWS `c5.metal`, Intel Xeon Platinum 8275CL Cascade Lake, Linux `7.0.0-1021-aws`, `kvm_intel` `nested=Y`, L0 `MSR_IA32_VMX_MISC = 0x000000007004c1e7` bit 30 = `1`, KVM `KVM_GET_MSRS(0x485) = 0x0000000020000165` bit 30 = `0`): ran `XL-005-int1` (`xen44 release`) to check L1 Xen visibility of bit 30; confirmed L1 bit 30 = `0` (`L2_RDMSR_0x485_VMX_MISC = 0x0000000020000025`, QMP `vmx-zero-len-inject = false`), stopped without running trigger, left `intlab` instance running for orchestrator.
- VMs started and stopped (all `xen44`, all KSM `0`, all overlays removed via `xenlab stop`):
  - `XL-005-a` (`aws`, `xen44 release`, `dom0_boot_id 01a0b663-4ab2-484b-ba72-8f7731d0326d`): X44-0030-02 (3 runs), X44-0035-01 release control + `insn_len=0` bit30=0 check, X44-0034-01 run 1.
  - `XL-005-b2` (`aws`, `xen44 release`, `dom0_boot_id e15f822b-2a3e-41c1-9808-68c1f67b073e`): X44-0034-01 run 2 (5 s window did not hit lock overlap).
  - `XL-005-b3` (`aws`, `xen44 release`, `dom0_boot_id aa26c5d2-0652-4f3b-ad08-24e3c7a344e1`): X44-0034-01 run 3 (deadlocked, confirmed at t+3 s and t+5 s).
  - `XL-005-b4` (`aws`, `xen44 release`, `dom0_boot_id 854060f0-dada-4245-b95d-7ea5454781b5`): X44-0034-01 run 4 (deadlocked at t=4 s, confirmed at t=6 s).
  - `XL-005-d1` (`aws`, `xen44 debug`, `dom0_boot_id 5f5ff43e-4779-4b02-b625-22c8846ab1b8`): X44-0035-01 debug run 1 (control + `hvm.c:1776` ASSERT panic).
  - `XL-005-d2` (`aws`, `xen44 debug`, `dom0_boot_id 6002631b-f324-4c36-9f8d-5e8ab6fd282d`): X44-0035-01 debug run 2 (control + `hvm.c:1776` ASSERT panic).
  - `XL-005-d3` (`aws`, `xen44 debug`, `dom0_boot_id cccb08a6-67c0-4ff8-aa45-dfd281d0a342`): X44-0035-01 debug run 3 (control + `hvm.c:1776` ASSERT panic).
  - `XL-005-int1` (`intlab`, `xen44 release`, `dom0_boot_id eb522a99-af79-4517-a355-f18287841301`): X44-0035-01 L1 `IA32_VMX_MISC` bit 30 visibility probe (`test-hvm64-xl005-vmx-misc` -> `0x0000000020000025`, `bit30=0`) and `test-hvm32-example` (`SUCCESS`); stopped and overlay deleted.
