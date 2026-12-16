| job (build/target) | wave | budget s | wall s | how it ended | last stats at s | jobs | execs | exec/s | corpus | cov | ft | crash | timeout | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main/cirrus | w2-main | 4500 | 4522 | normal | 4521 | 93 | 1567032 | 346 | 2169 | 26283 | 22481 | 0 | 0 | 0 |
| main/default-all | w3-mixed | 3600 | 3677 | normal | 3675 | 83 | 473604 | 128 | 7162 | 38151 | 38652 | 0 | 0 | 0 |
| main/ehci-tablet | w2-main | 4500 | 4560 | normal | 4559 | 94 | 1593224 | 349 | 1195 | 32915 | 28855 | 1 | 0 | 0 |
| main/ide-cd | w3-mixed | 3600 | 4200 | killed at secs+600 (a worker hung) | 975 | 48 | 449395 | 460 | 885 | 28944 | 26099 | 11 | 0 | 0 |
| main/ide-hd | w2-main | 4500 | 5100 | killed at secs+600 (a worker hung) | 216 | 20 | 114283 | 529 | 676 | 30525 | 23730 | 3 | 0 | 0 |
| main/intel-hda | w2-main | 4500 | 4523 | normal | 4523 | 93 | 1916388 | 423 | 1235 | 37525 | 32822 | 0 | 0 | 0 |
| main/lsi-scsi | w3-mixed | 3600 | 3651 | normal | 3645 | 82 | 706047 | 193 | 698 | 7962 | 16267 | 0 | 0 | 0 |
| main/pc-misc | w2-main | 4500 | 4522 | normal | 4522 | 93 | 1774487 | 392 | 1934 | 27939 | 27334 | 0 | 0 | 0 |
| main/rtl8139 | w2-main | 4500 | 4521 | normal | 4521 | 93 | 1403615 | 310 | 1216 | 21378 | 18065 | 0 | 0 | 0 |
| main/vga-std | w2-main | 4500 | 4542 | normal | 4541 | 93 | 1267602 | 279 | 1179 | 29415 | 23021 | 0 | 0 | 0 |
| main/xhci | w2-main | 4500 | 4521 | normal | 4520 | 93 | 1701992 | 376 | 975 | 24812 | 20287 | 0 | 0 | 0 |
| r43fix/cirrus | w1-r43fix | 4500 | 4502 | normal | 4502 | 93 | 2874766 | 638 | 1345 | 4407 | 10567 | 0 | 0 | 0 |
| r43fix/default-all | w3-mixed | 3600 | 3609 | normal | 3607 | 84 | 872600 | 241 | 4895 | 17815 | 22895 | 5 | 0 | 0 |
| r43fix/ehci-tablet | w1-r43fix | 4500 | 4562 | normal | 4561 | 94 | 3837164 | 841 | 619 | 3871 | 11059 | 1 | 0 | 0 |
| r43fix/ide-cd | w3-mixed | 3600 | 4200 | killed at secs+600 (a worker hung) | 387 | 26 | 387184 | 1000 | 629 | 9840 | 7680 | 0 | 0 | 0 |
| r43fix/ide-hd | w1-r43fix | 4500 | 5100 | killed at secs+600 (a worker hung) | 1378 | 51 | 1337609 | 970 | 479 | 3426 | 7143 | 1 | 0 | 0 |
| r43fix/intel-hda | w1-r43fix | 4500 | 4502 | normal | 4501 | 93 | 3972898 | 882 | 619 | 3021 | 8955 | 0 | 0 | 0 |
| r43fix/lsi-scsi | w3-mixed | 3600 | 3609 | normal | 3608 | 81 | 932313 | 258 | 616 | 3542 | 7485 | 0 | 9 | 0 |
| r43fix/pc-misc | w1-r43fix | 4500 | 4502 | normal | 4502 | 93 | 4200781 | 933 | 1045 | 3995 | 11090 | 0 | 0 | 0 |
| r43fix/rtl8139 | w1-r43fix | 4500 | 4595 | normal | 4595 | 94 | 2839455 | 617 | 632 | 2795 | 5449 | 0 | 0 | 0 |
| r43fix/vga-std | w1-r43fix | 4500 | 4505 | normal | 4505 | 93 | 2368667 | 525 | 790 | 3584 | 9078 | 0 | 0 | 0 |
| r43fix/xhci | w1-r43fix | 4500 | 4501 | normal | 4500 | 93 | 3782459 | 840 | 551 | 2922 | 5930 | 0 | 0 | 0 |
| release4.3/ide-hd | w3-mixed | 3600 | 4200 | killed at secs+600 (a worker hung) | 663 | 46 | 601857 | 907 | 528 | 10166 | 7346 | 27 | 0 | 0 |
| release4.3/vga-std | w3-mixed | 3600 | 3617 | normal | 3616 | 117 | 1498703 | 414 | 875 | 12295 | 9471 | 0 | 0 | 72 |

Total executions: 42,474,125; sum of per-job fuzzing time up to the last stats line: 85143 s (23.7 job-hours) on 8 shared cores.

Waves (logs/waves.log):
    == wave w1-r43fix start 2026-12-13T00:25:10Z secs=4500 jobs=r43fix:vga-std r43fix:ehci-tablet r43fix:pc-misc r43fix:rtl8139 r43fix:ide-hd r43fix:intel-hda r43fix:xhci r43fix:cirrus
    == wave w1-r43fix end 2026-12-13T01:50:10Z
    == wave w2-main start 2026-12-13T01:50:16Z secs=4500 jobs=main:vga-std main:ehci-tablet main:pc-misc main:rtl8139 main:ide-hd main:intel-hda main:xhci main:cirrus
    == wave w2-main end 2026-12-13T03:15:16Z
    == wave w3-mixed start 2026-12-13T03:15:16Z secs=3600 jobs=r43fix:ide-cd r43fix:lsi-scsi main:ide-cd main:lsi-scsi r43fix:default-all main:default-all release4.3:vga-std release4.3:ide-hd
    == wave w3-mixed end 2026-12-13T04:25:16Z
    == CAMPAIGN-DONE 2026-12-13T04:25:16Z
