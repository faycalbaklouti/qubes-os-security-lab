### Qubes OS release

No release had the bug. Only the development branch of `qubes-app-linux-usb-proxy` had it, from 10 to 15 Dec 2026. Commit [fbe494a2](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/fbe494a2c53d416c52ea2f21e180fe81ac7fe526) came in with a merge on 10 Dec, and [9d4e53d7](https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2) reverted it on 15 Dec. I reproduced the bug on Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53.

### Brief summary

A USB device attached to a qube couldn't be detached when dom0 ran the USB proxy built from the development branch in those days. `qvm-usb detach` failed, and the device stayed in that qube until it shut down.

### Steps to reproduce

1. In dom0, install `qubes-usb-proxy-dom0` built from QubesOS/qubes-app-linux-usb-proxy@4591e95c.
2. Restart `qubesd`: `sudo systemctl restart qubesd`.
3. List the USB devices: `qvm-usb list`.
4. Attach one of them to a running qube, here `work`: `qvm-usb attach work sys-usb:1-1`.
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

The handler that lists attached devices built each port with the frontend qube instead of the backend ([source](https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/4591e95c053a7092b42cee2216739e1d217ac4e5/qubesusbproxy/core3ext.py#L649-L659)). This handler code came with QubesOS/qubes-app-linux-usb-proxy@fbe494a2, "Query attachments from cache". The revert removed that code, so the open fix PR QubesOS/qubes-app-linux-usb-proxy#65 isn't needed anymore. I didn't test the development branch after the revert.

My live run covered the released 4.3.6 package, the build from 4591e95c and the head of #65, with one backend qube and one emulated USB device ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md)).

<details><summary>Trace of that run, with the qube names of the steps</summary>

The run used test qubes with other names. Here they are shown as `work` and `sys-usb`, and nothing else is changed. The raw logs are [usb-shipped.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-shipped.txt) and [usb-before-main.txt](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7dca3f82a69859c73bf7ed7678829d788f2cfe9f/proofs/QubesOS__qubes-app-linux-usb-proxy__65/usb-before-main.txt).

With `qubes-usb-proxy-dom0` 4.3.6:

```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb detach work sys-usb:1-1
rc=0
--- frontend sees: 0  (lsusb count of the stick in work)
```

With the build from 4591e95c:

```
$ qvm-usb attach work sys-usb:1-1
rc=0
$ qvm-usb detach work sys-usb:1-1
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1  (lsusb count of the stick in work)
$ qvm-usb detach work    (detach all)
Error: Device detach failed:  Device 1-1 not found or not attached to any VM!_
rc=1
--- frontend sees: 1
```

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, review by Claude Opus 5.5, Gemini 4 Neon, Claude Fable 5.2, Gemini 4 Carbon and GPT 6.3 Astra, text by Claude Opus 5.5 and Gemini 4 Neon.

Written with AI assistance.
