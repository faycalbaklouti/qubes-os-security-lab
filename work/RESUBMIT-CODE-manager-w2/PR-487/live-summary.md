# Live run of the 487 revision on Qubes OS 4.3.2 (15 Dec 2026, 15:39-15:45 UTC), extracted from live/logs/

Packages: official qubes-manager-4.3.25-1.fc41; test builds 1.0.rcmw2.487head (tag v4.3.25-1 plus the PR head 54f38f00) and 1.0.rcmw2.487c (tag plus the revision ee251b69). Throwaway qube rcmw2-hvm (halted HVM), device dom0:00_1f.3. Stock restored, rpm -V clean, qube removed (teardown.log).

## 1-official.log
```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after the first Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 SMBus', True)]
  assignments after the second Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  assignments after the replacement (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=-
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.3 SMBus', False)]
=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
=== prohibit: tick 'Prohibit start' and press OK on the Advanced tab (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
```

## 2a-pr-head.log
```
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=2a9006fe62beecbe
  assignments after the replacement (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.3 SMBus', True)]
```

## 2-with-the-commit.log
```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=797f0bc124f20e1f
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', True)]
  assignments after Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=-
=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=797f0bc124f20e1f
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after the first Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 SMBus', True)]
  assignments after the second Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=-
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=797f0bc124f20e1f
  assignments after the replacement (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=-
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.3 SMBus', False)]
=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=797f0bc124f20e1f
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
=== prohibit: tick 'Prohibit start' and press OK on the Advanced tab (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=797f0bc124f20e1f
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
```

## 3-official-again.log
```
=== strict-off: PCI device assigned with no-strict-reset=True; untick it in Qube Settings
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
=== strict-on: PCI device assigned with strict reset; tick no-strict-reset, Apply, untick, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (1) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after the first Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
  strict-reset dialog (2) lists (device, selected): [('00:1f.3 SMBus', True)]
  assignments after the second Apply (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:0x8086:0x2930::p0c0500 mode=required options=no-strict-reset=True
=== replace: only the assignment of a device that is gone has no-strict-reset=True; replace it with the device now at that port, Apply
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  assignments after the replacement (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=-
  strict-reset dialog (after-replacement) lists (device, selected): [('00:1f.3 SMBus', False)]
=== devices-normal: add a PCI device and choose 'no strict reset' for it, Apply; then remove the device, Apply (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  strict-reset dialog (new-device) lists (device, selected): [('00:1f.3 SMBus', False)]
  assignments after adding the device with 'no strict reset' chosen (fresh read from qubesd):
    rcmw2-hvm pci dom0:00_1f.3:* mode=required options=no-strict-reset=True
  assignments after removing the device (fresh read from qubesd):
    (no pci assignments)
=== prohibit: tick 'Prohibit start' and press OK on the Advanced tab (normal use)
  code under test: /usr/lib/python3.13/site-packages/qubesmanager/settings.py sha256=f8b1adf4817b33d3
  after OK (fresh read from qubesd): {'prohibit-start': 'Rationale for start prohibition...'}
```
