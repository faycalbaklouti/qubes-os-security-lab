### Qubes OS release

R4.3 (`qubes-video-companion-dom0` 4.3.2)

### Brief summary

`qvm-device webcam list` fails in dom0 while a running qube has a malformed webcam entry in its QubesDB. This needs `qubes-video-companion-dom0` in dom0. I reproduced it from a throwaway app qube, and any running qube can do the same, because each qube writes its own webcam entries. qubesd keeps running. The effect is a denial of service, not a security issue.

### Steps to reproduce

1. Have `qubes-video-companion-dom0` 4.3.2 installed in dom0.
2. Start a throwaway app qube and, as root in it, write one entry:

   ```sh
   qubesdb-write /webcam-devices/video0/parent webcam:video0
   ```

3. In dom0, run `qvm-device webcam list`.
4. In the same qube, as root, replace the entry with each of these in turn, and repeat step 3 after each line:

   ```sh
   qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video1/parent nocolon
   qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video2/parent usb:2-1 /webcam-devices/video2/formats/0 "$(printf '\377\376640x480x30')"
   ```

### Expected behavior

The command lists the webcam and exits 0.

### Actual behavior

The command exits 1 for each of the three entries:

```text
Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
```

The qubesd journal shows an unhandled exception each time:

| Entry | Exception |
|---|---|
| parent `webcam:video0` | `RecursionError: maximum recursion depth exceeded` |
| parent `nocolon` | `ValueError` |
| non-ASCII bytes in `formats/0` | `UnicodeDecodeError: 'ascii' codec can't decode` |

### Additional information

The extension [reads the webcam entries](https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/core3ext/qvc/__init__.py#L277-L298) of every running qube. It [doesn't check](https://github.com/QubesOS/qubes-video-companion/blob/59c77ad47812a9d540879420c1687540ee093257/core3ext/qvc/__init__.py#L98-L121) whether a webcam is its own parent, so a self-reference recurses until Python raises `RecursionError`.

Fix: QubesOS/qubes-video-companion#49 ([test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/901b079b0f6b64c76f99fff7d758485fe2fc704a/proofs/QubesOS__qubes-video-companion__49/README.md)). With it, the command lists the webcam and exits 0 for all three entries, and qubesd logs a warning instead. I didn't test attaching such a device to a running qube.

<details><summary>Run before the fix on Qubes OS 4.3.2: package built from release4.3 (tag v4.3.2-1), backend qube renamed</summary>

The complete run, before and after the fix, is [t49.log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/901b079b0f6b64c76f99fff7d758485fe2fc704a/proofs/QubesOS__qubes-video-companion__49/t49.log).

```text
######## vcd43base
qubes-video-companion-dom0-4.3.2-1.vcd########################################
qubes-video-companion-dom0-4.3.2-1.vcd43base.fc41.noarch
   suspended dm devices (before-restart):
   qubesd restarted: active
   suspended dm devices (after-restart):
   [valid webcam (parent usb:2-1, 640x480x30)] qvm-device webcam list -> exit 0
       backend:video3  Camera: unknown vendor Camera (unknown)
   [valid webcam (parent usb:2-1, 640x480x30)] qubesd journal since 2026-12-12 12:56:09: 0 tracebacks; errors:
   [self-referential parent webcam:video0] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [self-referential parent webcam:video0] qubesd journal since 2026-12-12 12:56:14: 23 tracebacks; errors:      23 RecursionError: maximum recursio;
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'backend' arg=b'' len(untrusted_payload)=0
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]:   File "/usr/lib/python3.13/site-packages/qvc/__init__.py", line 307, in on_device_get_webcam
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]:     yield WebcamDevice(Port(vm, port_id, "webcam"))
   [parent without colon] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [parent without colon] qubesd journal since 2026-12-12 12:56:20: 1 tracebacks; errors:       1 ValueError: ;
       journal: Dec 12 12:56:22 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'backend' arg=b'' len(untrusted_payload)=0
0000000   \   x   f   f   \   x   f   e   6   4   0   x   4   8   0   x
   [non-ASCII format bytes] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [non-ASCII format bytes] qubesd journal since 2026-12-12 12:56:25: 1 tracebacks; errors:       1 UnicodeDecodeError: 'ascii' codec ca;
       journal: Dec 12 12:56:27 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'backend' arg=b'' len(untrusted_payload)=0
   [non-ASCII format] attach attempt (reads formats): qubesadmin.exc.QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
```

</details>

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon, text by Claude Fable 5.2 and Claude Opus 5.5, title wording by Gemini 4 Neon.

Written with AI assistance.
