| Run | Session | Package | Before the session | `qvm-block ls` | `qvm-pci ls` | `block.Available` |
|---|---|---|---|---|---|---|
| 1 | rev-a | intermediate build | the 50 USB devices hot-plugged just before | 889 ms | 840 ms | 176.6 ms |
| 1 | prhead-a | PR head | quiet | 302 ms | 772 ms | 40.4 ms |
| 1 | rev-b | intermediate build | test qube crashed in the session before and was restarted | 1190 ms | 898 ms | 211.5 ms |
| 1 | prhead-b | PR head | quiet | 374 ms | 771 ms | 44.2 ms |
| 2 | rev2-a | this branch | quiet | 317 ms | 811 ms | 44.8 ms |
| 2 | prhead-c | PR head | quiet | 311 ms | 753 ms | 44.3 ms |
| 2 | rev2-b | this branch | quiet | 313 ms | 753 ms | 43.1 ms |
| 3 | rev2-c | this branch | fresh boot, USB devices re-added just before | 940 ms | 870 ms | 198.8 ms |
| 3 | prhead-e | PR head | quiet | 314 ms | 851 ms | 43.7 ms |
| 3 | rev2-d | this branch | test qube crashed in the session before and was restarted | 902 ms | 883 ms | 188.0 ms |
| 3 | prhead-f | PR head | quiet | 331 ms | 750 ms | 44.2 ms |
| 4 | prhead-g | PR head | quiet | 304 ms | 757 ms | 42.1 ms |
| 4 | rev2-e | this branch | quiet | 310 ms | 765 ms | 38.1 ms |
| 4 | prhead-h | PR head | quiet | 311 ms | 753 ms | 43.3 ms |
| 4 | rev2-f | this branch | quiet | 306 ms | 740 ms | 41.5 ms |
| 4 | prhead-probe | PR head | test qube killed and restarted just before (probe) | 1003 ms | 879 ms | 207.6 ms |

| Quiet sessions pooled, median (min-max) | `qvm-block ls` | `qvm-pci ls` | `qvm-usb ls` |
|---|---|---|---|
| this branch | 312 ms (289-335, n=60) | 760 ms (716-860, n=60) | 162 ms (148-202, n=60) |
| PR head | 315 ms (291-523, n=100) | 756 ms (713-822, n=100) | 159 ms (148-181, n=100) |
