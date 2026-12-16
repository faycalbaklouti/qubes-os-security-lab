### Shipped package, run 1 (build p855 of the pre-review tree 3138eef7, same listing code)
| what | stock-a | patched | stock-b |
|---|---|---|---|
| `qvm-block ls` wall clock | 402 (367-428) | 237 (217-270) | 406 (382-436) |
| `qvm-pci ls` wall clock | 343 (309-393) | 321 (282-371) | 366 (305-443) |
| `qvm-usb ls` wall clock | 253 (227-271) | 260 (229-272) | 264 (229-277) |
| `admin.vm.device.block.Available`, sum of per-qube medians | 74.8 | 32.1 | 77.4 |
| `admin.vm.device.block.Attached`, sum of per-qube medians | 17.2 | 15.9 | 16.6 |
| `admin.vm.device.pci.Available`, sum of per-qube medians | 128.1 | 99.0 | 121.0 |
| `admin.vm.device.pci.Attached`, sum of per-qube medians | 11.1 | 13.7 | 10.8 |
| `admin.vm.device.usb.Available`, sum of per-qube medians | 0.4 | 0.8 | 0.5 |
| `qvm-block attach` | 182 (168-207) | 147 (138-181) | 185 (168-234) |
| `qvm-block detach` | 171 (154-202) | 135 (126-160) | 167 (156-200) |
| qubesd restart until the Admin API answers (3 runs) | 1112 (1045-1130) | 912 (843-913) | 1088 (1043-1158) |

- stock-a: qubes-core-dom0-4.3.53-1.fc41.noarch, 13 running qubes of 23, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T19:51:12Z
- patched: qubes-core-dom0-4.3.53-1.p855.fc41.noarch, 13 running qubes of 23, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T19:52:54Z
- stock-b: qubes-core-dom0-4.3.53-1.fc41.noarch, 13 running qubes of 23, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T20:19:31Z

### Shipped package, run 2 (build p855b of the final tree 76272812)
| what | stock-c | patched-final | stock-d |
|---|---|---|---|
| `qvm-block ls` wall clock | 659 (515-736) | 370 (277-498) | 633 (569-725) |
| `qvm-pci ls` wall clock | 448 (390-533) | 424 (322-513) | 396 (369-543) |
| `qvm-usb ls` wall clock | 414 (348-436) | 434 (322-450) | 382 (297-440) |
| `admin.vm.device.block.Available`, sum of per-qube medians | 134.9 | 54.8 | 123.4 |
| `admin.vm.device.block.Attached`, sum of per-qube medians | 26.3 | 18.2 | 26.5 |
| `admin.vm.device.pci.Available`, sum of per-qube medians | 151.9 | 133.1 | 146.4 |
| `admin.vm.device.pci.Attached`, sum of per-qube medians | 15.1 | 18.2 | 16.4 |
| `admin.vm.device.usb.Available`, sum of per-qube medians | 0.6 | 0.5 | 0.5 |
| `qvm-block attach` | 282 (180-333) | 214 (184-252) | 284 (202-385) |
| `qvm-block detach` | 233 (177-298) | 218 (165-264) | 279 (215-312) |
| qubesd restart until the Admin API answers (3 runs) | 1477 (1472-1526) | 1128 (1095-1129) | 1383 (1309-1590) |

- stock-c: qubes-core-dom0-4.3.53-1.fc41.noarch, 14 running qubes of 24, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T20:37:30Z
- patched-final: qubes-core-dom0-4.3.53-1.p855b.fc41.noarch, 14 running qubes of 24, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T20:39:37Z
- stock-d: qubes-core-dom0-4.3.53-1.fc41.noarch, 14 running qubes of 24, 8 block devices listed, 22 PCI devices, KSM run=0, at 2026-12-16T20:41:36Z

### In-process, passes 1-2 (prototype tree 3138eef7)
| path | main | prototype |
|---|---|---|
| block Available, backend with 6 devices | 35.3/20.1; 63 / 78 | 5.9/5.4; 13 / 16 |
| block Available, dom0 with 3 devices | 13.7/17.4; 38 / 46 | 4.6/7.5; 13 / 16 |
| block Attached, one qube | 0.4/0.4; 1 / 1 | 0.4/0.9; 1 / 1 |
| get_device_attachments(backend), the pass run on every QubesDB change | 3.6/5.0; 13 / 16 | 3.6/4.5; 13 / 16 |
| pci Available, dom0 with 23 devices | 46.3/49.2; 0 / 93 | 22.1/23.2; 0 / 47 |
| pci Attached, one qube | 0.3/0.3; 1 / 1 | 0.2/0.2; 1 / 1 |
| `qubes.Qubes()` load, domain-load for every qube | 342/341; 312 / 445 | 304/255; 26 / 93 |

One `virDomain.XMLDesc()`: median over domains 0.150 ms (XML 2264-2809 bytes); lxml parse 0.020 ms; xenstore /libxl vbd records of one qube 0.97 ms, of every domain 10.2 ms; libvirt node device lookup+XMLDesc 0.74 ms. Environment of the first run: 13 running qubes of 24, 8 block devices.

### In-process, passes 3-4 (final tree 76272812)
| path | main | prototype |
|---|---|---|
| block Available, backend with 6 devices | 52.5/33.7; 66 / 78 | 10.2/6.3; 14 / 16 |
| block Available, dom0 with 3 devices | 19.9/24.6; 40 / 46 | 12.4/8.5; 14 / 16 |
| block Attached, one qube | 0.6/0.4; 1 / 1 | 0.8/0.4; 1 / 1 |
| get_device_attachments(backend), the pass run on every QubesDB change | 3.7/10.8; 14 / 16 | 6.0/7.0; 14 / 16 |
| pci Available, dom0 with 23 devices | 89.1/67.5; 0 / 93 | 41.5/45.0; 0 / 47 |
| pci Attached, one qube | 0.2/0.4; 1 / 1 | 1.0/0.5; 1 / 1 |
| `qubes.Qubes()` load, domain-load for every qube | 477/450; 336 / 445 | 357/285; 28 / 93 |

One `virDomain.XMLDesc()`: median over domains 0.240 ms (XML 2264-2809 bytes); lxml parse 0.020 ms; xenstore /libxl vbd records of one qube 0.94 ms, of every domain 14.3 ms; libvirt node device lookup+XMLDesc 0.67 ms. Environment of the first run: 14 running qubes of 24, 8 block devices.

