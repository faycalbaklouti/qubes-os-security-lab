<details><summary>Restart and load in qubesd, nested Qubes OS 4.4</summary>

```
$ python3 method/summarize.py .
```

Installed-package A/B, 316 qubes, all known to libvirt (R4.4 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2860 (2720-3002) | 2558 (2410-2722) | 1988 (1897-2059) | 4089 | 1187865 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 2415 (2326-2580) | 2111 (2031-2260) | 1563 (1528-1617) | 1239 | 390285 |

Installed-package A/B, 116 qubes, all known to libvirt (R4.4 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1221 (1185-1311) | 973 (930-1071) | 514 (498-534) | 1489 | 157665 |
| pr (qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 1149 (1094-1296) | 902 (853-1042) | 455 (433-508) | 439 | 50485 |

</details>

<details><summary>Restart and load in qubesd, nested Qubes OS 4.3.2</summary>

```
$ python3 method/summarize.py .
```

Installed-package A/B, 316 qubes, all known to libvirt (R4.3 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.3.55-1.r43main.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 26003 (25581-27464) | 25640 (25227-27104) | 22394 (21900-23371) | 4411 | 1289295 |
| pr (qubes-core-dom0-4.3.55-1.r43pr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 25988 (24721-28408) | 25613 (24369-27996) | 22451 (21733-23587) | 1249 | 393435 |

Installed-package A/B, 116 qubes, all known to libvirt (R4.3 lab)

| arm | sessions | restart | start | load in-process | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|---|
| stock (qubes-core-dom0-4.3.55-1.r43main.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 4742 (4494-5123) | 4450 (4226-4865) | 3761 (3548-3976) | 1611 | 171695 |
| pr (qubes-core-dom0-4.3.55-1.r43pr.fc41.noarch) | 2 x 20 restarts, 2 x 10 loads | 4659 (4498-5232) | 4404 (4208-4936) | 3577 (3478-4047) | 449 | 51635 |

</details>

<details><summary>Load of qubes.xml, bare metal Qubes OS 4.3.2</summary>

```
$ python3 method/summarize.py .
```

A/B of the load of a qubes.xml copy in offline mode (R4.3 bare metal)

| qubes | arm | loads | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|
| 16 | stock | 50 in 5 rounds | 125 (116-140) | 154 | 2040 |
| 16 | fix | 50 in 5 rounds | 123 (117-146) | 2 | 30 |
| 116 | stock | 50 in 5 rounds | 813 (777-853) | 1154 | 119140 |
| 116 | fix | 50 in 5 rounds | 736 (713-790) | 2 | 230 |
| 316 | stock | 50 in 5 rounds | 2541 (2505-2614) | 3154 | 893340 |
| 316 | fix | 50 in 5 rounds | 2015 (1983-2069) | 2 | 630 |

</details>

<details><summary>Load of qubes.xml, nested Qubes OS 4.4</summary>

```
$ python3 method/summarize.py .
```

A/B of the load of a qubes.xml copy in offline mode (R4.4 lab)

| qubes | arm | loads | load | sorts per load | `QubesVM.__lt__` calls per load |
|---|---|---|---|---|---|
| 16 | stock | 50 in 5 rounds | 18 (16-24) | 171 | 2295 |
| 16 | fix | 50 in 5 rounds | 17 (15-23) | 21 | 315 |
| 116 | stock | 50 in 5 rounds | 161 (134-233) | 1371 | 144095 |
| 116 | fix | 50 in 5 rounds | 100 (83-135) | 321 | 36915 |
| 316 | stock | 50 in 5 rounds | 935 (845-1203) | 3771 | 1087695 |
| 316 | fix | 50 in 5 rounds | 472 (432-625) | 921 | 290115 |

</details>
