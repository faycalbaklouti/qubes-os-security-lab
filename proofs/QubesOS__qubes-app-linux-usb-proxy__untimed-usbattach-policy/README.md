# USB attach port policy stays active after unplug while the frontend holds USBAttach open

On Qubes OS 4.3.2, the USB proxy adds an allow rule for the port before awaiting the attach service and removes it only in a finally block. If the frontend AppVM `test-usb-fe` holds that service open, the policy stays active after the device is unplugged. `test-usb-fe` then accesses a different device later plugged into the same port via `qubes.USB+<port_id>` without admin confirmation.

In this trace, `test-usb-fe` is the frontend AppVM and `test-usb-be` is the backend USB qube.

## Setup

| | |
|---|---|
| Release | Qubes OS 4.3.2 |
| Dom0 packages | `qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch`, `qubes-core-dom0-4.3.51-1.fc41.noarch` |
| Frontend template | `fedora-44-xfce` with `qubes-usb-proxy-4.3.6-1.fc44.noarch` |
| Xen | `4.19.5` |
| KSM | off, memory deduplication disabled (`/sys/kernel/mm/ksm/run = 0`) |
| Policy mode | legacy file policy evaluated through `/etc/qubes/policy.d/35-compat.policy` (`!compat-4.0`) |
| Source | `QubesOS/qubes-app-linux-usb-proxy` `qubesusbproxy/core3ext.py` |

## Scope

This folder holds a pre-fix reproduction only. The live run resolved the R4.3 policy file in `/etc/qubes-rpc/policy/` through `35-compat.policy`.

`release4.3` is pinned at ae8b6034f7c850afe231f787bdd4e210d3a30e41, where `qubesusbproxy/core3ext.py` lines 738-765 hold the policy add and the finally removal ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/ae8b6034f7c850afe231f787bdd4e210d3a30e41/qubesusbproxy/core3ext.py#L738-L765)).

`main` is pinned at 7c09f19ec50519fafa578d7edace23e6f8be8760, where `allow_usb_service()` is at lines 497-513 ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/7c09f19ec50519fafa578d7edace23e6f8be8760/qubesusbproxy/core3ext.py#L497-L513)). The attach call in `on_device_attach_usb()` is at lines 710-730 ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/7c09f19ec50519fafa578d7edace23e6f8be8760/qubesusbproxy/core3ext.py#L710-L730)). Qubes OS 4.4 (`main`) was verified by code inspection only.

## What was verified

The policy file `/etc/qubes-rpc/policy/qubes.USB+test-port` was active on Qubes OS 4.3.2. Policy evaluation returned `AllowResolution` while the file existed and `AccessDenied` after its removal.

For the end-to-end check, a USB device was attached to `test-usb-fe` with `qvm-usb attach`. `test-usb-fe` held `qubes.USBAttach` open, the device was physically unplugged, and a different device was plugged into the same port. `test-usb-fe` then called `qubes.USB+1-1` directly, without another admin attach.

## Observed output

```text
WITH legacy file -> action= AllowResolution rule= qubes.USB	+test-port	vault	sys-usb	allow user=root user= root
AFTER rm -> AccessDenied: no matching rule found
CONTROL before attach: [Request refused]
Policy file during hung USBAttach: [test-usb-fe test-usb-be allow,user=root]
qvm-usb list after unplug+replug: [test-usb-be:1-1  ?******: unknown vendor unknown usb device  ]
TEST call from test-usb-fe to NEW device on port 1-1 WITHOUT admin attach: [USB_BACKEND_ACCESSED_DESC=New_Hardware_Token]
Policy file after USBAttach eventually exits: [ls: cannot access '/etc/qubes-rpc/policy/qubes.USB+1-1': No such file or directory]
```

## Files

- [live-qubes432-usb-policy.log](live-qubes432-usb-policy.log): the complete live Qubes OS 4.3.2 trace.

Written with AI assistance: Claude Sonnet 5.6 wrote this proof page from the live Qubes OS 4.3.2 log and source, Gemini 4 Neon reviewed it, and no human checked it by hand.
