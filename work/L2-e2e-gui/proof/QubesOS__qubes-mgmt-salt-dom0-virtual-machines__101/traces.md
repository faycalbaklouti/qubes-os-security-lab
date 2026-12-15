Full trace of the live run (bare-metal Qubes OS 4.3.2 dom0 Salt; verbatim output of `t101.sh`, colour codes removed):

<details><summary>Before: stock 4.3.19 pillar file</summary>

```
qubesctl top.enable qvm.sys-gui-vnc pillar=true
# per case, in a private mount namespace with a test file over /etc/shadow:
unshare -m bash -c 'mount --bind /run/l2e-shadow/<case> /etc/shadow; qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash; salt-call --local --id=sys-gui-vnc --output=yaml pillar.get qvm:sys-gui-vnc-vm:password-hash'

== 2026-12-12T11:35:25Z qubes-mgmt-salt-dom0-virtual-machines#101 head 400dd3cbb7e2 (cherry-picked onto release4.3 as 5c4306b7)
host: dom0 Qubes release 4.3.2 (R4.3) kernel 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch
salt-3007.15-2.fc41.noarch
first member of group qubes: user
stock /srv/pillar/base/qvm/sys-gui-vnc.sls sha256 44283aa034fbdcab
PR file sha256 9f8e915266a9f448
test hashes: normal = openssl passwd -6 -salt l2esalt l2e-test-pw = $6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.; locked2 = '!!'; lockedhash = '!'+normal; star = '*'; empty = ''
        status:
            enabled

######## pillar file: stock
   /srv/pillar/base/qvm/sys-gui-vnc.sls sha256 44283aa034fbdcab
-- case normal
   getent shadow hash field: $6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   dom0 (qubesctl pillar.get):
     local:
         $6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case locked2
   getent shadow hash field: !!
   dom0 (qubesctl pillar.get):
         raise SaltRenderError(err_type, line_num, exc.problem_mark.buffer)
     salt.exceptions.SaltRenderError: did not find expected tag URI
     [CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
     local:
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case lockedhash
   getent shadow hash field: !$6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   dom0 (qubesctl pillar.get):
     salt.exceptions.SaltRenderError: could not determine a constructor for the tag '!$6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.'
       in "<unicode string>", line 19, column 24
     [CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
     local:
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case star
   getent shadow hash field: *
   dom0 (qubesctl pillar.get):
         raise SaltRenderError(err_type, line_num, exc.problem_mark.buffer)
     salt.exceptions.SaltRenderError: did not find expected alphabetic or numeric character
     [CRITICAL] Pillar render error: Rendering SLS 'qvm.sys-gui-vnc' failed. Please see master log for details.
     local:
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case empty
   getent shadow hash field: 
   dom0 (qubesctl pillar.get):
     local:
         $1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
```

</details>

<details><summary>After: this change</summary>

```
######## pillar file: pr
   /srv/pillar/base/qvm/sys-gui-vnc.sls sha256 9f8e915266a9f448
-- case normal
   getent shadow hash field: $6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   dom0 (qubesctl pillar.get):
     local:
         $6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case locked2
   getent shadow hash field: !!
   dom0 (qubesctl pillar.get):
     local:
         !!
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case lockedhash
   getent shadow hash field: !$6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   dom0 (qubesctl pillar.get):
     local:
         !$6$l2esalt$vyIOGmlbhzZXMYL2g/xU91ZKndYBqtEyuUGZNFuwwPAmc94rKfaclwhiTVH77K.l4Qm8V.6Q3KD.J05K.s/z4.
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case star
   getent shadow hash field: *
   dom0 (qubesctl pillar.get):
     local:
         *
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''
-- case empty
   getent shadow hash field: 
   dom0 (qubesctl pillar.get):
     local:
         !
   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):
     local: ''

######## restore
        - qvm.sys-gui-vnc.top
.......T.  c /srv/pillar/base/qvm/sys-gui-vnc.sls
qvm.top
```

</details>
