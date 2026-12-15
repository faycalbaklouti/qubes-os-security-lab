### Qubes OS release

No release had the bug, only builds from the development branch of `qubes-app-linux-usb-proxy` between 10 and 15 Dec 2026. I reproduced it on Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53.

### Brief summary

Detaching a USB device from a qube failed when dom0 ran the USB proxy built from the development branch in that period. `qvm-usb detach` returned an error, and the device stayed attached until the qube shut down.

### Steps to reproduce

1. Install `qubes-usb-proxy-dom0` built from QubesOS/qubes-app-linux-usb-proxy@4591e95c in dom0.
2. Restart `qubesd`: `sudo systemctl restart qubesd`.
3. List the USB devices with `qvm-usb list`. The steps below use `sys-usb:1-1`.
4. Attach that device to a running qube, here `work`: `qvm-usb attach work sys-usb:1-1`.
5. Detach it: `qvm-usb detach work sys-usb:1-1`.
6. Run `lsusb` in `work`.

### Expected behavior

Step 5 detaches the device, and `lsusb` in `work` no longer lists it. This is how the released `qubes-usb-proxy-dom0` 4.3.6 behaves.

### Actual behavior

Step 5 fails:

```
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
```

`lsusb` in `work` still lists the device.

### Additional information

The handler that lists attached devices built each port with the frontend qube instead of the backend ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/4591e95c053a7092b42cee2216739e1d217ac4e5/qubesusbproxy/core3ext.py#L649-L659)). Commit [fbe494a2](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/fbe494a2c53d416c52ea2f21e180fe81ac7fe526), "Query attachments from cache", brought this in with the [merge of 10 Dec](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/4591e95c053a7092b42cee2216739e1d217ac4e5). Commit [9d4e53d7](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2) reverted it on 15 Dec, so the open fix PR QubesOS/qubes-app-linux-usb-proxy#65 isn't needed anymore. I didn't test the development branch after the revert.

I ran the released 4.3.6 package, the build from `4591e95c` and the build of the fix PR at `a6c13960` live, with one backend qube and one emulated USB device ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md)).

<details><summary>Selected lines of that run, with the qube names of the steps</summary>

These are selected lines of the raw logs [usb-shipped.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-shipped.txt) and [usb-before-main.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-before-main.txt). `[...]` marks left-out lines. The run used test qubes with other names, shown here as `work` and `sys-usb`. Nothing else is changed.

With `qubes-usb-proxy-dom0` 4.3.6:

```
$ qvm-usb attach work sys-usb:1-1
rc=0
[...]
$ qvm-usb detach work sys-usb:1-1
rc=0
[...]
--- frontend sees: 0  (lsusb count of the stick in work)
```

With the build from `4591e95c`:

```
$ qvm-usb attach work sys-usb:1-1
rc=0
[...]
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
[...]
--- frontend sees: 1  (lsusb count of the stick in work)
$ qvm-usb detach work    (detach all)
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon and GPT 6.3 Astra, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
