### Qubes OS release

R4.3 (qubes-core-dom0 4.3.53, qubes-video-companion 4.3.2)

### Brief summary

With Qubes Video Companion installed in dom0, one malformed QubesDB entry in any webcam qube breaks `qvm-device webcam list`. qubesd logs an unhandled exception each time. Any of these triggers it: a self-referencing `parent`, a `parent` without a colon, or non-ASCII bytes in a format.

### Steps to reproduce

1. In a dom0 terminal, install `qubes-video-companion-dom0` and restart qubesd: `sudo systemctl restart qubesd`
2. In any running qube's terminal, as root: `qubesdb-write /webcam-devices/video0/parent "webcam:video0"`
3. In a dom0 terminal: `qvm-device webcam list`, then `journalctl -u qubesd` to see the traceback.

### Expected behavior

The command lists all webcams, including the affected one. qubesd only warns about its parent.

### Actual behavior

The command exits 1 with `Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.`

### Additional information

The parent entry is split on ":" and looked up without checks: https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/core3ext/qvc/__init__.py#L98-L119 (format decoding at L169).

Fix: QubesOS/qubes-video-companion#49. It skips such entries with a warning and accepts only a `usb:<id>` or `pci:<id>` parent. With it, the command exits 0 and lists the device.

I tested only listing, without a real webcam or an attach.

<details><summary>qubesd journal (self-referencing parent)</summary>

```
ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'<qube>' arg=b'' len(untrusted_payload)=0
  File "/usr/lib/python3.13/site-packages/qvc/__init__.py", line 307, in on_device_get_webcam
RecursionError: maximum recursion depth exceeded
```

The journal shows 23 such tracebacks.

</details>

Proof, with all four cases before and after the fix on Qubes OS 4.3.2: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5a91aafd5097a68215bb52ce4666df0394e804a2/proofs/QubesOS__qubes-video-companion__49/README.md

Written with AI assistance: an AI agent ran the test on a Qubes OS 4.3.2 system and wrote this text, and no person checked the results by hand.
