### Qubes OS release

No release: only the `main` branch of `qubes-app-linux-usb-proxy` had the bug, from QubesOS/qubes-app-linux-usb-proxy@fbe494a2 until its revert in QubesOS/qubes-app-linux-usb-proxy@9d4e53d7. I tested it on Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53.

### Brief summary

A USB device attached to a qube can't be detached when dom0 runs the USB proxy built from the main branch. `qvm-usb detach` fails, and the device stays in the qube until the qube shuts down.

### Steps to reproduce

1. In dom0, install `qubes-usb-proxy-dom0` built from `main` at commit 4591e95c.
2. Restart qubesd: `sudo systemctl restart qubesd`.
3. List the USB devices with `qvm-usb list`, then attach one to a running qube: `qvm-usb attach work sys-usb:1-1`.
4. Detach the USB devices of `work`: `qvm-usb detach work`.
5. Run `lsusb` in `work`.

### Expected behavior

Step 4 detaches the device, and `lsusb` in `work` no longer lists it, as with the released 4.3.6 package.

### Actual behavior

Step 4 fails:

```
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
```

`lsusb` in `work` still lists the device.

### Additional information

The handler that lists attached devices builds each port with the frontend qube instead of the backend ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/4591e95c053a7092b42cee2216739e1d217ac4e5/qubesusbproxy/core3ext.py#L649-L659)). This came with QubesOS/qubes-app-linux-usb-proxy@fbe494a2, "Query attachments from cache". QubesOS/qubes-app-linux-usb-proxy@9d4e53d7 reverts that commit on `main`, so QubesOS/qubes-app-linux-usb-proxy#65 isn't needed anymore. I didn't test `main` after the revert. I ran the released package, `main` and the fix live with one backend qube and one emulated USB device ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md)).

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, Gemini 4 Neon, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
