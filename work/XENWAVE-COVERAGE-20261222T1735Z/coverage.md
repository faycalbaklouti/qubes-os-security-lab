## Chunks per tree and class

| tree class | chunks | finder done | data only, not reviewed | ledger written in one go | redone |
|---|---|---|---|---|---|
| r43 BOOT | 18 | 17 | 1 | 14 | 0 |
| r43 D0 | 16 | 16 | 0 | 16 | 1 |
| r43 G | 84 | 84 | 0 | 6 | 1 |
| r44 BOOT | 70 | 60 | 10 | 58 | 1 |
| r44 D0 | 52 | 52 | 0 | 49 | 0 |
| r44 G | 265 | 265 | 0 | 36 | 8 |

## Calibration chunks (scored separately, and in no other count here)

| chunks | finder done | leads |
|---|---|---|
| 3 | 3 | 9 |

## Functions per tree and class (finder ledger verdicts)

| tree class | clean | lead | not-built | unreachable |
|---|---|---|---|---|
| r43 BOOT | 5 | 14 | 13 | 160 |
| r43 D0 | 17 | 31 | 19 | 241 |
| r43 G | 1121 | 183 | 93 | 460 |
| r44 BOOT | 30 | 73 | 129 | 991 |
| r44 D0 | 82 | 109 | 22 | 1038 |
| r44 G | 3833 | 614 | 464 | 1955 |

## Leads by verifier verdict

| verdict | all | by a verifier of another family | verifier's models not counted yet |
|---|---|---|---|
| code-note | 517 | 517 | 0 |
| confirmed-source | 11 | 11 | 0 |
| duplicate | 488 | 488 | 0 |
| needs-lab | 113 | 106 | 0 |
| refuted | 97 | 97 | 0 |

## Needs-lab leads

| lab result | leads |
|---|---|
| blocked | 28 |
| not-reproduced | 3 |
| pending | 27 |
| reproduced | 55 |

Leads with another verdict also have lab results, not counted above: blocked 2, reproduced 3. The findings list every reproduced lead, whatever its verdict.

## Clean-row spot checks

|  | rows |
|---|---|
| agree | 1411 |
| disagree | 8 |
| sampled | 1419 |

## Findings (confirmed from the source, or reproduced in the lab)

| lead | where | tree | verdict | lab | cross-family |
|---|---|---|---|---|---|
| V-001B-03 | xen/common/domctl.c:421 | r44 | needs-lab | reproduced | False |
| V-001B-04 | xen/common/event_2l.c:37 | r44 | needs-lab | reproduced | False |
| V-001C-03 | xen/common/domctl.c:421 | r44 | needs-lab | reproduced | True |
| V-002-01 | xen/common/compat/memory.c:213 | r44 | needs-lab | reproduced | False |
| V-003-01 | xen/common/sched/credit2.c:2664 | r44 | confirmed-source | - | True |
| V-009-02 | xen/arch/x86/cpu/hygon.c:40 | r44 | needs-lab | reproduced | False |
| V-016-01 | xen/drivers/passthrough/vtd/qinval.c:157 | r44 | needs-lab | reproduced | False |
| V-016-02 | xen/arch/x86/msi.c:1120 | r44 | needs-lab | reproduced | False |
| V-020-01 | xen/arch/x86/hpet.c:167 | r44 | needs-lab | reproduced | True |
| V-022-01 | tools/console/daemon/io.c:234 | r44 | needs-lab | reproduced | True |
| V-023-01 | tools/libs/light/libxl_device.c:1039 | r44 | needs-lab | reproduced | True |
| V-024-01 | tools/libs/light/libxl_qmp.c:1590 | r44 | needs-lab | reproduced | True |
| V-026-01 | tools/xenstored/core.c:1685 | r44 | needs-lab | reproduced | False |
| V-033-01 | xen/arch/x86/apic.c:1314 | r43 | needs-lab | reproduced | True |
| X43-0013-01 | xen/common/xenoprof.c:193 | r43 | needs-lab | reproduced | True |
| X43-0020-01 | xen/arch/x86/hvm/hvm.c:5061 | r43 | needs-lab | reproduced | True |
| X43-0112-01 | xen/arch/x86/spec_ctrl.c:2280 | r43 | needs-lab | reproduced | True |
| X44-0003-02 | xen/arch/x86/domain.c:1543 | r44 | needs-lab | reproduced | True |
| X44-0004-01 | xen/arch/x86/domain.c:2646 | r44 | code-note | reproduced | True |
| X44-0005-01 | xen/arch/x86/domctl.c:255 | r44 | needs-lab | reproduced | True |
| X44-0005-04 | xen/arch/x86/domctl.c:302 | r44 | needs-lab | reproduced | True |
| X44-0005-05 | xen/arch/x86/domctl.c:696 | r44 | confirmed-source | - | True |
| X44-0011-02 | xen/arch/x86/physdev.c:126 | r44 | needs-lab | reproduced | True |
| X44-0020-01 | xen/common/sched/compat.c:29 | r44 | needs-lab | reproduced | True |
| X44-0021-02 | xen/common/sched/core.c:1054 | r44 | confirmed-source | - | True |
| X44-0030-02 | xen/arch/x86/hvm/domain.c:268 | r44 | needs-lab | reproduced | True |
| X44-0034-01 | xen/arch/x86/hvm/hpet.c:431 | r44 | needs-lab | reproduced | True |
| X44-0053-01 | xen/arch/x86/hvm/vlapic.c:511 | r44 | confirmed-source | - | True |
| X44-0075-01 | xen/arch/x86/x86_emulate/private.h:768 | r44 | needs-lab | reproduced | True |
| X44-0078-03 | xen/arch/x86/x86_emulate/x86_emulate.c:7208 | r44 | code-note | reproduced | True |
| X44-0122-04 | xen/arch/x86/mm/p2m-pod.c:681 | r44 | needs-lab | reproduced | True |
| X44-0130-02 | xen/common/compat/memory.c:193 | r44 | confirmed-source | - | True |
| X44-0133-01 | xen/common/memory.c:1995 | r44 | confirmed-source | - | True |
| X44-0134-01 | xen/common/page_alloc.c:1106 | r44 | needs-lab | reproduced | True |
| X44-0137-02 | xen/include/xen/mm.h:606 | r44 | needs-lab | reproduced | True |
| X44-0144-04 | xen/arch/x86/irq.c:1030 | r44 | needs-lab | reproduced | True |
| X44-0146-02 | xen/arch/x86/irq.c:3070 | r44 | needs-lab | reproduced | True |
| X44-0147R-02 | xen/arch/x86/msi.c:1278 | r44 | needs-lab | reproduced | True |
| X44-0147R-04 | xen/arch/x86/msi.c:363 | r44 | needs-lab | reproduced | True |
| X44-0147R-06 | xen/arch/x86/msi.c:1085 | r44 | needs-lab | reproduced | True |
| X44-0153-01 | xen/drivers/passthrough/amd/iommu_cmd.c:60 | r44 | needs-lab | reproduced | True |
| X44-0155-01 | xen/drivers/passthrough/amd/iommu_init.c:1582 | r44 | needs-lab | reproduced | True |
| X44-0159-01 | xen/drivers/passthrough/iommu.c:634 | r44 | confirmed-source | - | True |
| X44-0159-02 | xen/drivers/passthrough/iommu.c:678 | r44 | confirmed-source | - | True |
| X44-0179-01 | xen/arch/x86/include/asm/flushtlb.h:27 | r44 | needs-lab | reproduced | True |
| X44-0180-01 | xen/arch/x86/include/asm/processor.h:248 | r44 | needs-lab | reproduced | True |
| X44-0180-02 | xen/arch/x86/include/asm/spec_ctrl.h:141 | r44 | needs-lab | reproduced | True |
| X44-0190-02 | xen/common/rcupdate.c:702 | r44 | needs-lab | reproduced | True |
| X44-0202-01 | xen/drivers/char/console.c:885 | r44 | confirmed-source | - | True |
| X44-0212-05 | tools/console/daemon/io.c:351 | r44 | confirmed-source | - | True |
| X44-0216-01 | tools/libs/light/libxl_create.c:2264 | r44 | needs-lab | reproduced | True |
| X44-0216-03 | tools/libs/light/libxl_create.c:2365 | r44 | confirmed-source | - | True |
| X44-0218-01 | tools/libs/light/libxl_device.c:1837 | r44 | needs-lab | reproduced | True |
| X44-0218-02 | tools/libs/light/libxl_device.c:1752 | r44 | needs-lab | reproduced | True |
| X44-0219-03 | tools/libs/light/libxl_disk.c:1197 | r44 | needs-lab | reproduced | True |
| X44-0226-02 | tools/libs/light/libxl_dom_suspend.c:306 | r44 | needs-lab | reproduced | True |
| X44-0226-04 | tools/libs/light/libxl_dom_suspend.c:118 | r44 | needs-lab | reproduced | True |
| X44-0229-01 | tools/libs/light/libxl_event.c:689 | r44 | needs-lab | reproduced | True |
| X44-0231-01 | tools/libs/light/libxl_internal.c:56 | r44 | needs-lab | reproduced | True |
| X44-0243-02 | tools/libs/light/libxl_qmp.c:1590 | r44 | needs-lab | reproduced | True |
| X44-0247-01 | tools/vchan/vchan-socket-proxy.c:286 | r44 | needs-lab | reproduced | True |
| X44-0249-02 | tools/xenstored/core.c:1737 | r44 | needs-lab | reproduced | True |
| X44-0249R-06 | tools/xenstored/core.c:2427 | r44 | needs-lab | reproduced | True |
| X44-0253-04 | tools/xenstored/domain.c:1884 | r44 | needs-lab | reproduced | True |
| X44-0254-01 | tools/xenstored/hashtable.c:89 | r44 | needs-lab | reproduced | True |
| X44-0275-01 | xen/arch/x86/debug.c:99 | r44 | needs-lab | reproduced | True |
| X44-0322-01 | xen/arch/x86/cpu/amd.c:700 | r44 | code-note | reproduced | True |
| X44-0343-01 | xen/arch/x86/spec_ctrl.c:2149 | r44 | needs-lab | reproduced | True |
| X44-0343-02 | xen/arch/x86/spec_ctrl.c:2378 | r44 | needs-lab | reproduced | True |

## Variants of replaced first passes, kept because a lab lane tested them

| lead | where | verdict | found by | replaced by | lab lane | lab |
|---|---|---|---|---|---|---|
| V-001B-03 | xen/common/domctl.c:421 | needs-lab | XV-001B | XV-001C | XL-058 | reproduced |
| V-001B-04 | xen/common/event_2l.c:37 | needs-lab | XV-001B | XV-001C | XL-059 | reproduced |
| V-002-01 | xen/common/compat/memory.c:213 | needs-lab | XV-002 | XV-002B | XL-003 | reproduced |
| V-009-02 | xen/arch/x86/cpu/hygon.c:40 | needs-lab | XV-009 | XV-009B | XL-004 | reproduced |
| V-016-01 | xen/drivers/passthrough/vtd/qinval.c:157 | needs-lab | XV-016 | XV-016B | XL-016 | reproduced |
| V-016-02 | xen/arch/x86/msi.c:1120 | needs-lab | XV-016 | XV-016B | XL-016 | reproduced |
| V-026-01 | tools/xenstored/core.c:1685 | needs-lab | XV-026 | XV-026S | XL-034 | reproduced |

A second pass doesn't reuse the first pass's variant ids, so it may list one of these defects again under its own id.
