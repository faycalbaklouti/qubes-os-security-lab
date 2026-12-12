Full traces of the live run (bare-metal Qubes OS 4.3.2 dom0; verbatim output of `t49.sh`):

<details><summary>Before: release4.3 qubesd extension</summary>

```
# backend qube (root), one case at a time:
qubesdb-rm /webcam-devices/; qubesdb-write /webcam-devices/video0/parent "webcam:video0"
# dom0:
qvm-device webcam list; journalctl -u qubesd --since <case start>

######## vcd43base
qubes-video-companion-dom0-4.3.2-1.vcd########################################
qubes-video-companion-dom0-4.3.2-1.vcd43base.fc41.noarch
   suspended dm devices (before-restart): 
   qubesd restarted: active
   suspended dm devices (after-restart): 
   [valid webcam (parent usb:2-1, 640x480x30)] qvm-device webcam list -> exit 0
       e2e-l2-cam2:video3  Camera: unknown vendor Camera (unknown)  
   [valid webcam (parent usb:2-1, 640x480x30)] qubesd journal since 2026-12-12 12:56:09: 0 tracebacks; errors: 
   [self-referential parent webcam:video0] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [self-referential parent webcam:video0] qubesd journal since 2026-12-12 12:56:14: 23 tracebacks; errors:      23 RecursionError: maximum recursio;
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'e2e-l2-cam2' arg=b'' len(untrusted_payload)=0
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]:   File "/usr/lib/python3.13/site-packages/qvc/__init__.py", line 307, in on_device_get_webcam
       journal: Dec 12 12:56:18 dom0 qubesd[1144450]:     yield WebcamDevice(Port(vm, port_id, "webcam"))
   [parent without colon] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [parent without colon] qubesd journal since 2026-12-12 12:56:20: 1 tracebacks; errors:       1 ValueError: ;
       journal: Dec 12 12:56:22 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'e2e-l2-cam2' arg=b'' len(untrusted_payload)=0
0000000   \   x   f   f   \   x   f   e   6   4   0   x   4   8   0   x
   [non-ASCII format bytes] qvm-device webcam list -> exit 1
       Error: Failed to list 'webcam' devices, this device type either does not exist or you do not have access to it.
   [non-ASCII format bytes] qubesd journal since 2026-12-12 12:56:25: 1 tracebacks; errors:       1 UnicodeDecodeError: 'ascii' codec ca;
       journal: Dec 12 12:56:27 dom0 qubesd[1144450]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.device.webcam.Available' dest=b'e2e-l2-cam2' arg=b'' len(untrusted_payload)=0
   [non-ASCII format] attach attempt (reads formats): qubesadmin.exc.QubesDaemonAccessError: Got empty response from qubesd. See journalctl in dom0 for details.
```

</details>

<details><summary>After: release4.3 + this commit</summary>

```
######## vcd4349
qubes-video-companion-dom0-4.3.2-1.vcd########################################
qubes-video-companion-dom0-4.3.2-1.vcd4349.fc41.noarch
   suspended dm devices (before-restart): 
   qubesd restarted: active
   suspended dm devices (after-restart): 
   [valid webcam (parent usb:2-1, 640x480x30)] qvm-device webcam list -> exit 0
       e2e-l2-cam2:video3  Camera: unknown vendor Camera (unknown)  
   [valid webcam (parent usb:2-1, 640x480x30)] qubesd journal since 2026-12-12 12:56:38: 0 tracebacks; errors: 
   [self-referential parent webcam:video0] qvm-device webcam list -> exit 0
       e2e-l2-cam2:video0  Camera: unknown vendor Camera  
   [self-referential parent webcam:video0] qubesd journal since 2026-12-12 12:56:43: 0 tracebacks; errors: 
       journal: Dec 12 12:56:45 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video0 has invalid parent property
       journal: Dec 12 12:56:45 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video0 has invalid parent property
       journal: Dec 12 12:56:45 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video0 has invalid parent property
   [parent without colon] qvm-device webcam list -> exit 0
       e2e-l2-cam2:video1  Camera: unknown vendor Camera  
   [parent without colon] qubesd journal since 2026-12-12 12:56:47: 0 tracebacks; errors: 
       journal: Dec 12 12:56:49 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video1 has invalid parent property
       journal: Dec 12 12:56:49 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video1 has invalid parent property
       journal: Dec 12 12:56:49 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Device video1 has invalid parent property
0000000   \   x   f   f   \   x   f   e   6   4   0   x   4   8   0   x
   [non-ASCII format bytes] qvm-device webcam list -> exit 0
       e2e-l2-cam2:video2  Camera: unknown vendor Camera (unknown)  
   [non-ASCII format bytes] qubesd journal since 2026-12-12 12:56:51: 0 tracebacks; errors: 
       journal: Dec 12 12:56:53 dom0 qubesd[1144828]: WARNING: vm.e2e-l2-cam2: Invalid format
   [non-ASCII format] attach attempt (reads formats): Error: VM not running, cannot attach device, do you mean `assign`?

######## restore: remove qubes-video-companion-dom0 (not installed before the test)
   package qubes-video-companion-dom0 is not installed
   suspended dm devices (before-restart): 
   qubesd restarted: active
   suspended dm devices (after-restart): 
```

</details>
