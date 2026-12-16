# Context for the shape round: QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102

Reported symptom (QubesOS/qubes-issues#11416): an interface qube (`sys-gui`, `sys-gui-gpu`, `sys-gui-vnc`) keeps global write access to the Admin API after the user lowers `admin-global-permissions` from `rwx` to `ro` in pillar, or removes it, and applies the state again. The state run reports success, and the three `rwx` lines stay in `/etc/qubes/policy.d/include/admin-global-rwx`.

Owner: the `gui_common(vmname)` macro in `qvm/template-gui.jinja`, the only place in the formula that writes an interface qube's lines into the two global include files. The three state files below call it. The include files are shared: qubes-core-dom0 ships them as `%config(noreplace)` files whose header asks users to add their own entries, and other qubes' lines live there too. So the state may remove only its own lines and never manage the whole file. `admin-global-ro` includes `admin-global-rwx`, so `rwx` lines also grant the read services.

What was searched for an existing helper: `git grep` for `file.replace`, `file.line`, `blockreplace`, `file.absent`, `mode: delete`, `regex_escape` and `admin-global` on `main`. The formula's only `file.replace` states are in `qvm/usb-keyboard.sls` (below, Marek's code by `git blame`): they substitute a kernel option with `pattern` and `repl`. `file.line` appears only in a comment in `qvm/hide-usb-from-dom0.sls`, and the other names don't appear. No state removes lines it appended. The repository has no unit tests (CI only builds the RPM), so no test fixture exists.

Duplication counts in `qvm/template-gui.jinja`, main / head: the pillar lookup of `admin-global-permissions` 2 / 1; the three-line entry text 2 / 1; `file.append:` 3 / 2; `file.replace:` 0 / 1.

Tested end to end before (14 Dec) on Qubes OS 4.3.2 dom0 with RPMs built from main, this tree and this tree reverted, plus the stock 4.3.19 package and this commit on release4.3. The fix package passed all 15 checks of the test script. Those checks include a new `rwx` setup, a dry run that writes nothing, an unchanged second run that changes nothing, `ro` back to `rwx`, other lines and file mode kept, the policy linter, and a qube named `sys.gui` next to `sys-gui`. main, stock and reverted fail 11 of 15. The installed macro file hashes equal this tree's file. Full record: proof-README-9bd0b3a8.md (context file).

## qvm/template-gui.jinja at the PR head (whole file)

```jinja
# -*- coding: utf-8 -*-
# vim: set syntax=yaml ts=2 sw=2 sts=2 et :

##
# GUI Virtual Machine Common State Template
# ==============================
##

{% macro gui_common(vmname) -%}
# Setup Qubes RPC policy
{{ vmname }}-rpc:
  file.managed:
    - name: /etc/qubes/policy.d/50-gui-{{ vmname }}.policy
    - contents: |
        policy.EvalGUI  +qubes.ClipboardPaste         {{ vmname }}             dom0                             allow
        policy.EvalGUI  +qubes.ClipboardPaste+text    {{ vmname }}             dom0                             allow
        policy.EvalGUI  +qubes.ClipboardPaste+image   {{ vmname }}             dom0                             allow
        qubes.GetImageRGBA                  *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        qubes.GetAppmenus                   *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        qubes.ClipboardCopy                 +   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        qubes.ClipboardPaste                +   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        # TODO: limit to templates related to @tag:guivm-{{ vmname }} only
        qubes.GetAppmenus                   *   {{ vmname }}             @type:TemplateVM                 allow
        qubes.SetMonitorLayout              *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        qubes.StartApp                      *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
        qubes.StartApp                      *   {{ vmname }}             @dispvm:@tag:guivm-{{ vmname }}  allow
        qubes.SyncAppMenus                  *   @tag:guivm-{{ vmname }}  dom0                        allow   target={{ vmname }}
        qubes.WindowIconUpdater             *   @tag:guivm-{{ vmname }}  dom0                        allow   target={{ vmname }}
        qubes.Notifications                 *   @tag:guivm-{{ vmname }}  @default                    allow   target={{ vmname }} autostart=no
        qubes.WaitForSession                *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow
{%- if 'psu' in salt['pillar.get']('qvm:' + vmname + ':dummy-modules', []) %}
        qubes.PowerSupply                   *   {{ vmname }}             @default                         allow target=dom0
{%- endif %}
{%- if 'backlight' in salt['pillar.get']('qvm:' + vmname + ':dummy-modules', []) %}
        qubes.SetBrightness                 *   {{ vmname }}             @default                         allow target=dom0
{%- endif %}

        # Parts of Admin API necessary for GUI-related tools to work
        admin.vm.List                       *   {{ vmname }}             dom0                             allow
        admin.vm.List                       *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow target=dom0
        admin.Events                        *   {{ vmname }}             dom0                             allow
        admin.Events                        *   {{ vmname }}             @tag:guivm-{{ vmname }}          allow target=dom0
        admin.label.Get                     *   {{ vmname }}             dom0                             allow
        admin.label.Index                   *   {{ vmname }}             dom0                             allow
        admin.vm.feature.Set +keyboard-layout   {{ vmname }}             {{ vmname }}                     allow target=dom0
        admin.vm.property.Get               *   {{ vmname }}             dom0                             allow
        admin.vm.volume.List                *   {{ vmname }}             dom0                             allow
        admin.vm.device.pci.Available       *   {{ vmname }}             dom0                             allow
        admin.vm.device.mic.Available       *   {{ vmname }}             dom0                             allow
        admin.vm.feature.Get        +internal   {{ vmname }}             dom0                             allow
        admin.vm.feature.Get        +servicevm  {{ vmname }}             dom0                             allow
        # TODO: find a way to avoid this one (ram, cpu usage)
        admin.vm.CurrentState               *   {{ vmname }}             dom0                             allow

# GuiVM (AdminVM) with local 'rwx' permissions
{{ vmname }}-admin-local-rwx:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-local-rwx
    - text: |
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0

# GuiVM (AdminVM) with global 'ro' or 'rwx' permissions, as set in pillar;
# entries for a value that pillar doesn't set are removed
{% set vmname_re = vmname|regex_escape %}
{% for permissions in ['ro', 'rwx'] %}
{{ vmname }}-admin-global-{{ permissions }}:
{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == permissions %}
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-{{ permissions }}
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% else %}
  file.replace:
    - name: /etc/qubes/policy.d/include/admin-global-{{ permissions }}
    - pattern: '^{{ vmname_re }} (@adminvm|@tag:guivm-{{ vmname_re }}|{{ vmname_re }}) allow target=dom0$\n?'
    - repl: ''
    # no .bak copy: policy tools list every file in include/
    - backup: False
{% endif %}
{% endfor %}
{%- endmacro %}
```

## Callers, pillar defaults, and the existing file.replace idiom

```text
--- qvm/sys-gui.sls
qvm/sys-gui.sls:25:{% from "qvm/template-gui.jinja" import gui_common -%}
qvm/sys-gui.sls:67:{{ gui_common(defaults.name) }}
--- qvm/sys-gui-gpu.sls
qvm/sys-gui-gpu.sls:22:{% from "qvm/template-gui.jinja" import gui_common -%}
qvm/sys-gui-gpu.sls:84:{{ gui_common(defaults.name) }}
--- qvm/sys-gui-vnc.sls
qvm/sys-gui-vnc.sls:25:{% from "qvm/template-gui.jinja" import gui_common -%}
qvm/sys-gui-vnc.sls:52:{{ gui_common(defaults.name) }}
--- pillar/qvm/sys-gui.sls
qvm:
    sys-gui:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
            - backlight--- pillar/qvm/sys-gui-gpu.sls
# -*- coding: utf-8 -*-
# vim: set syntax=yaml ts=2 sw=2 sts=2 et :

# 'user' refers to the first dom0 user in 'qubes' group
{% set user = salt['group.info']('qubes').get('members')[0] %}
# 'password_hash' is obtained from /etc/shadow with corresponding
# user set above.
{% set password_hash = salt['cmd.run']("getent shadow " + user).split(":")[1] %}

# Default password is set to '123456'
{% if password_hash == '' %}
{% set password_hash = '$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11' %}
{% endif %}

qvm:
    sys-gui-gpu:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
    sys-gui-gpu-vm:
        password-hash: {{ password_hash }}
--- pillar/qvm/sys-gui-vnc.sls
# -*- coding: utf-8 -*-
# vim: set syntax=yaml ts=2 sw=2 sts=2 et :

# 'user' refers to the first dom0 user in 'qubes' group
{% set user = salt['group.info']('qubes').get('members')[0] %}
# 'password_hash' is obtained from /etc/shadow with corresponding
# user set above.
{% set password_hash = salt['cmd.run']("getent shadow " + user).split(":")[1] %}

# Default password is set to '123456'
{% if password_hash == '' %}
{% set password_hash = '$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11' %}
{% endif %}

qvm:
    sys-gui-vnc:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
    sys-gui-vnc-vm:
        password-hash: {{ password_hash }}
--- qvm/usb-keyboard.sls lines 37-49 (existing file.replace use on main)
unhide-usb-from-dom0-uefi:
  file.replace:
    - name: {{ uefi_xen_cfg }}
    - pattern: ' rd.qubes.hide_all_usb'
    - repl: ' usbcore.authorized_default=0'
    - onlyif: test -f {{ uefi_xen_cfg }}

unhide-usb-from-dom0-grub:
  file.replace:
    - name: /etc/default/grub
    - pattern: ' rd.qubes.hide_all_usb'
    - repl: ' usbcore.authorized_default=0'
    - onlyif: test -f /etc/default/grub
```

## The shipped include files (qubes-core-admin, packaged in qubes-core-dom0)

```text
--- qubes-rpc-policy/admin-global-rwx (qubes-core-admin 2f4ebb5d)
## This file is included from all global read-write admin.* policy files
## _in default configuration_. To allow only specific action,
## edit specific policy file.

## Note that policy parsing stops at the first match.

## Please use a single # to start your custom comments

## Add your entries here, make sure to append "target=dom0" to all allow/ask actions

--- qubes-rpc-policy/admin-global-ro
## This file is included from all global read-only admin.* policy files
## _in default configuration_. To allow only specific action,
## edit specific policy file.

## Note that policy parsing stops at the first match.

## Please use a single # to start your custom comments

## Include all already having write access
!include include/admin-global-rwx

## Add your entries here, make sure to append "target=dom0" to all allow/ask actions

--- rpm_spec/core-dom0.spec.in
%attr(0664,root,qubes) %config(noreplace) /etc/qubes/policy.d/include/admin-global-ro
%attr(0664,root,qubes) %config(noreplace) /etc/qubes/policy.d/include/admin-global-rwx
```
