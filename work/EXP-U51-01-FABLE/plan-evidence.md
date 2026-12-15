# Evidence for the plan (EXP-U51-01-FABLE)

Collected by the author from the sources named in each section. Code excerpts are copies; nothing here is a proposal.

## 1. The code on main e0836d5 (qvm/template-gui.jinja, lines 55-84)

```
# GuiVM (AdminVM) with local 'rwx' permissions
{{ vmname }}-admin-local-rwx:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-local-rwx
    - text: |
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0

# GuiVM (AdminVM) with global 'ro' permissions
{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'ro' %}
{{ vmname }}-admin-global-ro:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-ro
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% endif %}

{% if salt['pillar.get']('qvm:' + vmname + ':admin-global-permissions') == 'rwx' %}
# GuiVM (AdminVM) with global 'rwx' permissions
{{ vmname }}-admin-global-rwx:
  file.append:
    - name: /etc/qubes/policy.d/include/admin-global-rwx
    - text: |
        {{ vmname }} @adminvm allow target=dom0
        {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
        {{ vmname }} {{ vmname }} allow target=dom0
{% endif %}
{%- endmacro %}
```

Shipped pillar (pillar/qvm/sys-gui.sls; sys-gui-gpu.sls and sys-gui-vnc.sls carry the same key):

```
qvm:
    sys-gui:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
            - backlight
```

## 2. Maintainer's comment on QubesOS/qubes-issues#11323 (https://github.com/QubesOS/qubes-issues/issues/11323#issuecomment-7331052918, 2026-12-02T00:52:24Z)

> Assigning devices is inherently privileged operation. When setting up limited Interface qube, such operations should not be granted (at least not without extra filtering - for example by allowing just specific devices). The salt formula for sys-gui (and similar) is _not_ that - it's just moving GUI to another qube, but give if full control over the system (see `admin-global-permissions: 'rwx'` in pillar). But, if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices). Something in between requires manual configuration not covered by salt formula we provide.
> 
> > 2\. Per-qube `devices_denied` bypassed by `mode='auto-attach'`
> 
> This is very much intentional. `devices_denied` is supposed to protect against accidental manual attach to a wrong qube (miss-click in the UI). UI for setting blocked devices says that explicitly - see sentence at the top: https://gitlab.com/QubesOS/qubes-desktop-linux-manager/-/jobs/18443695566/artifacts/file/screenshots/global-config-attachments.png
> 
> 
> In short: stuff works as intended.

## 3. Live observation by the verification lane (Qubes OS 4.3.2, qubes-mgmt-salt-dom0-virtual-machines 4.3.19, their raw log)

After a fresh setup with the shipped pillar (rwx), the pillar was changed to 'ro' and the documented commands were run again:

```
        admin-global-permissions: 'ro'
  apply qvm.sys-gui (dom0 highstate) rc=0
  include/admin-global-rwx: 3 sys-gui line(s)
  include/admin-global-ro: 3 sys-gui line(s)
  include/admin-local-rwx: 2 sys-gui line(s)
  policy admin.vm.Create.AppVM+fedora-44-xfce: ALLOW [admin-global-rwx:11]
  policy admin.property.Set+stats_interval: ALLOW [admin-global-rwx:11]
  live admin.vm.Create.AppVM+fedora-44-xfce: rc=0 out='0|' err=''
  live admin.property.Set+stats_interval=6: rc=0 out='0|' err=''
  dom0 check: created-by-gui EXISTS (created by sys-gui)
  dom0 check: stats_interval=6 (was 3)
```

With the three sys-gui lines removed from include/admin-global-rwx by hand:

```
  include/admin-global-rwx: 0 sys-gui line(s)
  include/admin-global-ro: 3 sys-gui line(s)
  live admin.vm.List: rc=0 out='0|dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000' err=''
  live admin.property.Get+default_kernel: rc=0 out='0|default=False type=str 6.18.64-1.fc41' err=''
  live admin.vm.Create.AppVM+fedora-44-xfce: rc=126 out='' err='Request refused'
  live admin.property.Set+stats_interval=6: rc=126 out='' err='Request refused'
```

## 4. The include files as shipped by qubes-core-dom0 4.3.53 (read in a 4.3.2 dom0)

```
-rw-rw-r-- 1 root qubes  440 Oct 17 00:00 /etc/qubes/policy.d/include/admin-global-ro
-rw-rw-r-- 1 root qubes  363 Oct 17 00:00 /etc/qubes/policy.d/include/admin-global-rwx
rpm file flags: cn (config, noreplace) for both
```

include/admin-global-ro:

```
## This file is included from all global read-only admin.* policy files
## _in default configuration_. To allow only specific action,
## edit specific policy file.

## Note that policy parsing stops at the first match.

## Please use a single # to start your custom comments

## Include all already having write access
!include include/admin-global-rwx

## Add your entries here, make sure to append "target=dom0" to all allow/ask actions

```

Services that the installed 90-admin-default.policy routes to include/admin-global-rwx (22):
admin.backup.Cancel admin.backup.Execute admin.vm.CreateDisposable admin.label.Create admin.label.Remove admin.pool.Add admin.pool.Remove admin.pool.Set.ephemeral_volatile admin.pool.Set.revisions_to_keep admin.property.Reset admin.property.Set admin.vm.Create.AppVM admin.vm.Create.DispVM admin.vm.Create.RemoteVM admin.vm.Create.StandaloneVM admin.vm.Create.TemplateVM admin.vm.CreateInPool.AppVM admin.vm.CreateInPool.DispVM admin.vm.CreateInPool.RemoteVM admin.vm.CreateInPool.StandaloneVM admin.vm.CreateInPool.TemplateVM admin.vm.Remove

To include/admin-global-ro (18):
admin.deviceclass.List admin.Events admin.label.Get admin.label.Index admin.label.List admin.pool.Info admin.pool.List admin.pool.ListDrivers admin.pool.UsageDetails admin.pool.volume.List admin.property.Get admin.property.GetAll admin.property.GetDefault admin.property.Help admin.property.List admin.vm.List admin.vm.Stats admin.vmclass.List

## 5. Salt 3007.15 as installed in dom0 (salt-3007.15-2.fc41), read with inspect.getsource

states.file.replace signature: (name, pattern, repl, count=0, flags=8, bufsize=1, append_if_not_found=False, prepend_if_not_found=False, not_found_content=None, backup='.bak', show_changes=True, ignore_if_missing=False, backslash_literal=False, encoding=None)

modules.file.replace: maps the whole file, runs re.subn(cpattern, repl, r_data, count) over it, compares orig_file with new_file to decide has_changes, writes through fopen(path, "w") (same inode), then check_perms(path, None, pre_user, pre_group, pre_mode); "if backup and has_changes and not dry_run: shutil.move(temp_file, f\"{path}{backup}\")".

modules.file._set_line, delete branch: "elif mode == \"delete\" and match: lines = [line for line in lines if line != match[0]]", where match is the list of lines that match the expression; modules.file.line then writes with salt.utils.atomicfile.atomic_open(path, "w").

## 6. The repository's existing use of file.replace (qvm/usb-keyboard.sls:37-49, commit 8522468 by marmarek)

```
unhide-usb-from-dom0-uefi:
  file.replace:
    - name: {{ uefi_xen_cfg }}
    - pattern: ' rd.qubes.hide_all_usb'
    - repl: ' usbcore.authorized_default=0'
    - onlyif: test -f {{ uefi_xen_cfg }}
```

## 7. qrexec 4.3.15 policy admin API (read in dom0)

policy.include.List returns the name of every regular file in /etc/qubes/policy.d/include (no suffix filter). The policy loader reads include files only when a policy file names them.

## 8. Open pull requests that touch qvm/template-gui.jinja

#74 (3nprob): hunk at lines 41-53. #98 (fepitre): hunk at lines 32-37. #97 and #101 touch other files. QubesOS/qubes-doc#1779 adds developer/system/gui-domain.rst and an index entry.
