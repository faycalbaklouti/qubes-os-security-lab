### Qubes OS release

R4.3.2 (qubes-mgmt-salt-dom0-virtual-machines 4.3.19-1.fc41). main has the same lines.

### Brief summary

An attacker who controls a limited sys-gui can assign dom0's PCI devices to the qubes it displays and change their settings through the Admin API. In #11323, limited means the interface qube's pillar omits `admin-global-permissions`. The shipped pillar sets `rwx`, which gives full control by design. This affects users who enabled sys-gui or its GPU or VNC variant and removed the key. With stock packages, dom0 accepted the assignment and saved it in `qubes.xml`. It also accepted the assignment with `ro`.

This is separate from #11416: it happens on a new limited setup, and its fix QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 changes only the global lines.

### Steps to reproduce

1. In dom0, apply the policy part of the formula for a test interface qube named `test-gui`, with no pillar for it:
   ```
   sudo tee /srv/salt/test_gui.sls > /dev/null <<'EOF'
   {% from "qvm/template-gui.jinja" import gui_common -%}
   {{ gui_common('test-gui') }}
   EOF
   sudo qubesctl --dom0-only state.sls test_gui
   ```
2. Create `test-gui` and an app qube it displays, then start `test-gui`:
   ```
   qvm-create --class AppVM --template fedora-44-xfce --label black --prop netvm= --prop guivm= --prop memory=600 --prop maxmem=0 --prop qrexec_timeout=300 test-gui
   qvm-create --class AppVM --template fedora-44-xfce --label blue --prop netvm= --prop guivm=test-gui work
   qvm-start test-gui
   ```
3. In dom0, write a request that assigns one of dom0's PCI devices to `work`, and copy it into `test-gui`. The device here is `00_14.2`:
   ```
   python3 -c "import qubesadmin; from qubesadmin.device_protocol import DeviceAssignment; app = qubesadmin.Qubes(); dev = app.domains['dom0'].devices['pci']['00_14.2']; open('/tmp/assign-work', 'wb').write(DeviceAssignment(dev, frontend_domain=app.domains['work'], mode='required', options={'permissive': 'True', 'no-strict-reset': 'True'}).serialize())"
   qvm-run -p --no-gui test-gui 'cat > /tmp/assign-work' < /tmp/assign-work
   ```
4. Send the request from `test-gui`, then look for the device in `qubes.xml`:
   ```
   qvm-run -p --no-gui test-gui 'qrexec-client-vm work admin.vm.device.pci.Assign+dom0+00_14.2 < /tmp/assign-work' | od -c | head -3
   grep -n -C 1 '00_14.2' /var/lib/qubes/qubes.xml
   ```

### Expected behavior

dom0 refuses the call (`Request refused`). According to #11323, a limited interface qube "should get only permissions necessary to use the system (but not modify its configuration, including devices)".

### Actual behavior

dom0 accepts the call (answer `0`). dom0 saves both options with the assignment in `qubes.xml`. Assigning the device to `test-gui` itself works the same way. It can also change `work`'s settings, including its label. dom0 refuses the calls that create a qube or act on a qube that `test-gui` doesn't display. `work` was never started, so no device was passed through.

### Additional information

- Cause: the formula adds the interface qube to `include/admin-local-rwx` for itself and the qubes it displays, in every mode ([template-gui.jinja, lines 55-61](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L55-L61)). The key selects only the global lines. Device calls check policy only for the receiving qube (#11323).
- Which local operations should a limited interface qube keep? In a control run, moving the two lines by hand to `admin-local-ro` refused the assignment and the property change, but also `admin.vm.Shutdown`. No GUI session ran with that change, and the next run of the formula would append the lines again.
- Should `ro`, the other option on the [GUI domain page](https://doc.qubes-os.org/en/latest/user/advanced-topics/gui-domain.html), limit the local rights in the same way?
- Related to #11323.

[collapsed: Testing and verification]

[collapsed: Without the key, then with ro]

[collapsed: Control: the two lines in admin-local-ro]

Written with AI assistance: Claude Opus 5.5 found the bug and wrote this text, Gemini 4 Neon reproduced it and rated its priority, and GPT 6.3 Astra reviewed the text, with no step checked by hand.
