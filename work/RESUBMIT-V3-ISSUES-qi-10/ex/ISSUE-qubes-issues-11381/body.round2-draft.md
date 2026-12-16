### Qubes OS release

R4.3 (qubes-core-dom0 4.3.53, qubes-video-companion 4.3.2)

### Brief summary

With Qubes Video Companion installed in dom0, `qvm-device webcam list` fails when any qube that offers webcams has a malformed webcam entry in its QubesDB. One bad entry is enough to break the whole listing, and qubesd logs an unhandled exception each time. Three entries do this: a `parent` that points to the device itself, a `parent` without a colon, and non-ASCII bytes in a format.

### Steps to reproduce

1. In a dom0 terminal, install `qubes-video-companion-dom0` and restart qubesd: `sudo systemctl restart qubesd`
2. In a terminal of any running qube, as root: `qubesdb-write /webcam-devices/video0/parent "webcam:video0"`
3. In a dom0 terminal: `qvm-device webcam list`, then `journalctl -u qubesd` to see the traceback.

### Expected behavior

The webcams are listed, including the bad entry, and qubesd only logs a warning about its parent.

### Actual behavior

The command exits 1 with `Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.`

### Additional information

The parent entry is split on ":" and looked up without checks: https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/core3ext/qvc/__init__.py#L98-L119 (the format is decoded at L169 of the same file).

Fix: QubesOS/qubes-video-companion#49. It skips such entries with a warning and accepts only a `usb:<id>` or `pci:<id>` parent. With it, the command exits 0 and lists the device.

I only tested listing, without a real webcam and without an attach.

<details><summary>qubesd journal (self-referencing parent)</summary>

```
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'<qube>' arg=b'' len(untrusted_payload)=0
  File "/usr/lib/python3.13/site-packages/qvc/__init__.py", line 307, in on_device_get_webcam
RecursionError: maximum recursion depth exceeded
```

The journal has 23 tracebacks like this one.

</details>

Proof, with all four cases before and after the fix on Qubes OS 4.3.2: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/901b079b0f6b64c76f99fff7d758485fe2fc704a/proofs/QubesOS__qubes-video-companion__49/README.md

Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text; no person checked the results by hand.
