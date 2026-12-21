## Not counted: the counts below leave these out

| problem |
|---|
| XV-R05 is finished, but no queue line lists its finder lanes: its verdicts are not counted |
| XV-SW01 is finished, but no queue line lists its finder lanes: its verdicts are not counted |
| XL-042 is finished, but no brief lists its leads: its results are not counted |
| XL-003: the result for V-002-01 (reproduced) is not shown, because no lead in the table has it |
| XL-004: the result for V-009-02 (reproduced) is not shown, because no lead in the table has it |

## Chunks per tree and class

| tree class | chunks | finder done | data only, not reviewed | ledger written in one go | redone |
|---|---|---|---|---|---|
| r43 BOOT | 18 | 17 | 1 | 0 | 0 |
| r43 D0 | 16 | 16 | 0 | 15 | 1 |
| r43 G | 84 | 84 | 0 | 4 | 1 |
| r44 BOOT | 70 | 60 | 10 | 14 | 1 |
| r44 D0 | 52 | 52 | 0 | 49 | 0 |
| r44 G | 265 | 265 | 0 | 7 | 7 |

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
| r44 G | 3836 | 612 | 464 | 1954 |

## Leads by verifier verdict

| verdict | all | by a verifier of another family | verifier's models not counted yet |
|---|---|---|---|
| code-note | 516 | 324 | 127 |
| confirmed-source | 12 | 10 | 1 |
| duplicate | 453 | 286 | 120 |
| needs-lab | 105 | 58 | 20 |
| no verdict yet | 24 | 0 | 0 |
| refuted | 88 | 64 | 17 |

## Needs-lab leads

| lab result | leads |
|---|---|
| pending | 102 |
| reproduced | 3 |

## Clean-row spot checks

|  | rows |
|---|---|
| agree | 1345 |
| disagree | 8 |
| sampled | 1353 |

## Findings (confirmed from the source, or reproduced in the lab)

| lead | where | tree | verdict | lab | cross-family |
|---|---|---|---|---|---|
| V-003-01 | xen/common/sched/credit2.c:2664 | r44 | confirmed-source | - | True |
| X44-0005-05 | xen/arch/x86/domctl.c:696 | r44 | confirmed-source | - | unknown |
| X44-0011-02 | xen/arch/x86/physdev.c:126 | r44 | needs-lab | reproduced | unknown |
| X44-0020-01 | xen/common/sched/compat.c:29 | r44 | needs-lab | reproduced | unknown |
| X44-0021-02 | xen/common/sched/core.c:1054 | r44 | confirmed-source | - | True |
| X44-0053-01 | xen/arch/x86/hvm/vlapic.c:511 | r44 | confirmed-source | - | True |
| X44-0075-01 | xen/arch/x86/x86_emulate/private.h:768 | r44 | needs-lab | reproduced | False |
| X44-0078-03 | xen/arch/x86/x86_emulate/x86_emulate.c:7208 | r44 | code-note | reproduced | unknown |
| X44-0102-01 | xen/common/event_channel.c:330 | r44 | confirmed-source | - | False |
| X44-0130-02 | xen/common/compat/memory.c:193 | r44 | confirmed-source | - | True |
| X44-0133-01 | xen/common/memory.c:1995 | r44 | confirmed-source | - | True |
| X44-0159-01 | xen/drivers/passthrough/iommu.c:634 | r44 | confirmed-source | - | True |
| X44-0159-02 | xen/drivers/passthrough/iommu.c:678 | r44 | confirmed-source | - | True |
| X44-0202-01 | xen/drivers/char/console.c:885 | r44 | confirmed-source | - | True |
| X44-0212-05 | tools/console/daemon/io.c:351 | r44 | confirmed-source | - | True |
| X44-0216-03 | tools/libs/light/libxl_create.c:2365 | r44 | confirmed-source | - | True |
| X44-0322-01 | xen/arch/x86/cpu/amd.c:700 | r44 | code-note | reproduced | unknown |

Second passes not finished yet, so these first passes still count: XV-008, XV-011, XV-015, XV-016, XV-026.

Verifier lanes without recorded transcript model counts: XV-001C, XV-002B, XV-007B, XV-009B, XV-032S, XV-040, XV-042, XV-043, XV-044, XV-045, XV-046, XV-047, XV-048, XV-049, XV-050, XV-PILOT-C, XV-R02, XV-R03, XV-R04.
