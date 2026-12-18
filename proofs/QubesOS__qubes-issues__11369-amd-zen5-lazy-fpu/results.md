| Run | Boot | Xen FPU switching | Qube type | Result | Reads with AVX state in use |
|---|---|---|---|---|---|
| `L0-hvm-xin-covert-20-int` | `c7005865` | lazy | HVM | 64/64 payload bits | 36,266,155 of 345,216,421 (10.5%) |
| `L0-hvm-xin-covert-50` | `c7005865` | lazy | HVM | excluded: the sender started after the receiver's window ([excluded/](excluded/)) | 0 of 675,160,976 (0.0%) |
| `L0-hvm-xin-passive-avx2` | `c7005865` | lazy | HVM | 20/20 windows, 0 false positives | 78,355,240 of 495,909,869 (15.8%) |
| `L0-hvm-xin-passive-sha512` | `c7005865` | lazy | HVM | 20/20 windows, 0 false positives | 75,956,910 of 496,045,259 (15.3%) |
| `L0-xin-covert-10` | `c7005865` | lazy | PVH | 52/64 payload bits | 10,538,473 of 304,545,789 (3.5%) |
| `L0-xin-covert-10-int` | `c7005865` | lazy | PVH | 64/64 payload bits | 18,481,046 of 295,199,523 (6.3%) |
| `L0-xin-covert-20` | `c7005865` | lazy | PVH | 62/64 payload bits | 33,306,868 of 371,634,671 (9.0%) |
| `L0-xin-covert-20-int` | `c7005865` | lazy | PVH | 64/64 payload bits | 36,725,644 of 344,732,343 (10.7%) |
| `L0-xin-covert-5` | `c7005865` | lazy | PVH | 17/64 payload bits | 2,333,505 of 233,481,232 (1.0%) |
| `L0-xin-covert-5-int` | `c7005865` | lazy | PVH | 63/64 payload bits | 9,512,023 of 228,001,115 (4.2%) |
| `L0-xin-covert-5-int-b` | `c7005865` | lazy | PVH | 60/64 payload bits | 9,238,610 of 227,920,098 (4.1%) |
| `L0-xin-covert-50` | `c7005865` | lazy | PVH | 64/64 payload bits | 86,277,505 of 552,579,640 (15.6%) |
| `L0-xin-covert-50-int` | `c7005865` | lazy | PVH | 64/64 payload bits | 91,940,186 of 495,614,629 (18.6%) |
| `L0-xin-passive-avx2` | `c7005865` | lazy | PVH | 20/20 windows, 0 false positives | 79,274,509 of 496,094,473 (16.0%) |
| `L0-xin-passive-sha512` | `c7005865` | lazy | PVH | 20/20 windows, 0 false positives | 78,743,958 of 495,799,507 (15.9%) |
| `L0b-hvm-xin-covert-20-int` | `c7005865` | lazy | HVM | 64/64 payload bits | 36,650,901 of 345,100,413 (10.6%) |
| `L0b-hvm-xin-covert-50` | `c7005865` | lazy | HVM | 63/64 payload bits | 84,463,994 of 561,138,072 (15.1%) |
| `L0b-hvm-xin-passive-avx2` | `c7005865` | lazy | HVM | 20/20 windows, 0 false positives | 77,855,061 of 496,084,292 (15.7%) |
| `L0b-hvm-xin-passive-sha512` | `c7005865` | lazy | HVM | 20/20 windows, 0 false positives | 77,518,109 of 496,280,372 (15.6%) |
| `E1-hvm-xin-covert-20-int` | `1eae1072` | eager | HVM | no-signal | 0 of 345,363,461 (0.0%) |
| `E1-hvm-xin-covert-50` | `1eae1072` | eager | HVM | no-signal | 0 of 561,032,382 (0.0%) |
| `E1-hvm-xin-passive-avx2` | `1eae1072` | eager | HVM | no-signal | 0 of 496,393,919 (0.0%) |
| `E1-hvm-xin-passive-sha512` | `1eae1072` | eager | HVM | no-signal | 0 of 496,780,876 (0.0%) |
| `E1-xin-covert-10` | `1eae1072` | eager | PVH | no-signal | 0 of 304,612,373 (0.0%) |
| `E1-xin-covert-10-int` | `1eae1072` | eager | PVH | no-signal | 0 of 295,183,784 (0.0%) |
| `E1-xin-covert-20` | `1eae1072` | eager | PVH | no-signal | 0 of 372,134,399 (0.0%) |
| `E1-xin-covert-20-int` | `1eae1072` | eager | PVH | no-signal | 0 of 345,435,524 (0.0%) |
| `E1-xin-covert-5` | `1eae1072` | eager | PVH | no-signal | 0 of 233,667,937 (0.0%) |
| `E1-xin-covert-5-int` | `1eae1072` | eager | PVH | no-signal | 0 of 227,930,981 (0.0%) |
| `E1-xin-covert-5-int-b` | `1eae1072` | eager | PVH | no-signal | 0 of 228,007,471 (0.0%) |
| `E1-xin-covert-50` | `1eae1072` | eager | PVH | no-signal | 0 of 562,473,912 (0.0%) |
| `E1-xin-covert-50-int` | `1eae1072` | eager | PVH | no-signal | 0 of 495,320,717 (0.0%) |
| `E1-xin-passive-avx2` | `1eae1072` | eager | PVH | no-signal | 0 of 496,389,592 (0.0%) |
| `E1-xin-passive-sha512` | `1eae1072` | eager | PVH | no-signal | 0 of 495,609,501 (0.0%) |
| `L1-xin-covert-10` | `f8bc13c0` | lazy | PVH | 58/64 payload bits | 12,112,920 of 303,710,820 (4.0%) |
| `L1-xin-covert-20` | `f8bc13c0` | lazy | PVH | 62/64 payload bits | 31,915,206 of 371,950,125 (8.6%) |
| `L1-xin-covert-5` | `f8bc13c0` | lazy | PVH | 17/64 payload bits | 2,409,113 of 233,477,149 (1.0%) |
| `L1-xin-covert-50` | `f8bc13c0` | lazy | PVH | 64/64 payload bits | 83,416,158 of 561,708,901 (14.9%) |
| `L1-xin-covert-50-int` | `f8bc13c0` | lazy | PVH | 64/64 payload bits | 92,565,392 of 495,295,400 (18.7%) |
| `L1-xin-passive-avx2` | `f8bc13c0` | lazy | PVH | 20/20 windows, 0 false positives | 77,460,249 of 495,944,378 (15.6%) |
| `L1-xin-passive-sha512` | `f8bc13c0` | lazy | PVH | 20/20 windows, 0 false positives | 78,039,128 of 495,838,598 (15.7%) |
| `L2-xin-covert-10` | `7fec2931` | lazy | PVH | 58/64 payload bits | 12,174,483 of 303,309,151 (4.0%) |
| `L2-xin-covert-20` | `7fec2931` | lazy | PVH | 62/64 payload bits | 31,546,695 of 371,440,332 (8.5%) |
| `L2-xin-covert-5` | `7fec2931` | lazy | PVH | 20/64 payload bits | 2,230,999 of 231,009,176 (1.0%) |
| `L2-xin-covert-50` | `7fec2931` | lazy | PVH | 64/64 payload bits | 84,698,720 of 561,741,413 (15.1%) |
| `L2-xin-covert-50-int` | `7fec2931` | lazy | PVH | 64/64 payload bits | 91,595,061 of 494,789,152 (18.5%) |
| `L2-xin-passive-avx2` | `7fec2931` | lazy | PVH | 20/20 windows, 0 false positives | 76,788,806 of 495,658,550 (15.5%) |
| `L2-xin-passive-sha512` | `7fec2931` | lazy | PVH | 20/20 windows, 0 false positives | 77,592,278 of 495,648,588 (15.7%) |
| `E2-xin-covert-10` | `906edb3a` | eager | PVH | no-signal | 0 of 303,554,933 (0.0%) |
| `E2-xin-covert-20` | `906edb3a` | eager | PVH | no-signal | 0 of 371,982,104 (0.0%) |
| `E2-xin-covert-5` | `906edb3a` | eager | PVH | no-signal | 0 of 232,407,542 (0.0%) |
| `E2-xin-covert-50` | `906edb3a` | eager | PVH | no-signal | 0 of 561,628,366 (0.0%) |
| `E2-xin-covert-50-int` | `906edb3a` | eager | PVH | no-signal | 0 of 495,137,214 (0.0%) |
| `E2-xin-passive-avx2` | `906edb3a` | eager | PVH | no-signal | 0 of 495,914,701 (0.0%) |
| `E2-xin-passive-sha512` | `906edb3a` | eager | PVH | no-signal | 0 of 495,205,606 (0.0%) |
| `L0-raw raw pvh` | `c7005865` | lazy | raw PVH domain | 110/200 windows of 100 ms with at least 1% | 528,076,980 of 1,113,776,320 (47.4%) |
| `L0-raw raw pv` | `c7005865` | lazy | raw PV domain | 110/200 windows of 100 ms with at least 1% | 533,086,551 of 1,124,933,376 (47.4%) |
| `E1-raw raw pvh` | `1eae1072` | eager | raw PVH domain | 0/200 windows of 100 ms with at least 1% | 0 of 1,110,870,720 (0.0%) |
| `E1-raw raw pv` | `1eae1072` | eager | raw PV domain | 0/200 windows of 100 ms with at least 1% | 0 of 1,129,290,496 (0.0%) |
