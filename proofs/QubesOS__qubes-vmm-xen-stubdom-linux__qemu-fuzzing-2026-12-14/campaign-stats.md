# audit campaign statistics

One row per fuzz job and host. Built from each job's `run.log` and `fuzz.log` by `harness/campaign-stats.py`.
"fuzz time" is libFuzzer's own time up to the last stats line; "crash" counts saved artifacts.

## Wave 1, build-host-1 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on), 13:51-15:07 UTC

| job (build/target) | waves | budget s | wall s | how it ended | fuzz time s | jobs | execs | exec/s | corpus | cov | ft | crash | timeout | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main2/default-all | 1 | 3600 | 3669 | normal | 3666 | 83 | 534083 | 145 | 730 | 11095 | 19814 | 0 | 0 | 0 |
| main2/ide-cd | 1 | 3600 | 3645 | normal | 3642 | 83 | 1803300 | 495 | 835 | 9040 | 19685 | 0 | 0 | 0 |
| main2/ide-hd | 1 | 4500 | 4553 | normal | 4550 | 93 | 2190151 | 481 | 1019 | 9303 | 28730 | 0 | 0 | 0 |
| master/lsi-unplug | 1 | 4500 | 4595 | normal | 4592 | 93 | 238334 | 51 | 757 | 6242 | 14863 | 0 | 0 | 0 |
| r43f2/default-all | 1 | 3600 | 3632 | normal | 3629 | 83 | 970412 | 267 | 773 | 6579 | 11095 | 0 | 0 | 0 |
| r43f2/ide-cd | 1 | 3600 | 3615 | normal | 3612 | 83 | 3199609 | 885 | 702 | 3826 | 8455 | 0 | 0 | 0 |
| r43f2/ide-hd | 1 | 4500 | 4516 | normal | 4513 | 96 | 3900714 | 864 | 663 | 3638 | 8962 | 5 | 0 | 0 |
| r43f2/xenplat | 1 | 4500 | 4516 | normal | 4513 | 93 | 210500 | 46 | 332 | 3255 | 4404 | 0 | 0 | 0 |

Total executions: 13,047,103; total fuzzing time: 32717 s (9.09 job-hours).

## Waves 2 and 3, build-host-2 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330, KSM on), 14:35-15:51 and 15:53-16:54 UTC

Rows with 2 waves add up both runs of that job.

| job (build/target) | waves | budget s | wall s | how it ended | fuzz time s | jobs | execs | exec/s | corpus | cov | ft | crash | timeout | oom |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main2/lsi-unplug | 1 | 3600 | 3655 | normal | 3654 | 83 | 340387 | 93 | 844 | 6489 | 15838 | 0 | 0 | 0 |
| main2/xenplat | 2 | 8100 | 8120 | normal | 8119 | 176 | 497421 | 61 | 616 | 22956 | 16887 | 0 | 0 | 0 |
| main2/xenpt-x550-perm | 2 | 8100 | 8276 | normal | 8275 | 178 | 1021447 | 123 | 362 | 15113 | 11513 | 0 | 0 | 0 |
| main2/xenpt-x550 | 2 | 8100 | 8276 | normal | 8274 | 178 | 1021549 | 123 | 319 | 13951 | 10872 | 0 | 0 | 0 |
| main2/xenpt-xhci | 1 | 4500 | 4595 | normal | 4594 | 94 | 555026 | 120 | 256 | 4648 | 10081 | 0 | 0 | 0 |
| master/lsi-unplug | 1 | 3600 | 3677 | normal | 3675 | 83 | 370209 | 100 | 1033 | 20418 | 17473 | 0 | 0 | 0 |
| master/xenplat | 1 | 4500 | 4514 | normal | 4513 | 93 | 319798 | 70 | 570 | 9129 | 15402 | 0 | 0 | 0 |
| r43f2/lsi-unplug | 1 | 3600 | 3613 | normal | 3612 | 83 | 448648 | 124 | 557 | 2654 | 5740 | 0 | 0 | 0 |
| r43f2/xenplat | 1 | 3600 | 3681 | normal | 3681 | 84 | 325777 | 88 | 486 | 8310 | 6564 | 0 | 0 | 0 |
| r43f2/xenpt-x550-perm | 1 | 4500 | 4584 | normal | 4583 | 94 | 639272 | 139 | 183 | 1569 | 3288 | 0 | 0 | 0 |
| r43f2/xenpt-x550 | 2 | 8100 | 8258 | normal | 8256 | 178 | 1169504 | 141 | 287 | 4980 | 4487 | 0 | 0 | 0 |
| r43f2/xenpt-xhci | 1 | 4500 | 4584 | normal | 4583 | 94 | 642529 | 140 | 169 | 1381 | 3250 | 0 | 0 | 0 |

Total executions: 7,351,567; total fuzzing time: 65819 s (18.28 job-hours).

## Totals

20,398,670 inputs in 98,536 s of fuzzing (27.4 job-hours) on 8 cores per wave.
The only saved artifacts are the 5 in `r43f2/ide-hd` (wave 1): all trim-reset.
