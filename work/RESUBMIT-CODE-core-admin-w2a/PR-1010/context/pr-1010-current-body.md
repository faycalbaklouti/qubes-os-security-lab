`admin.vm.tag.Set` refuses protected tags (`created-by-*`, `guivm-*`, `audiovm-*`, `relayvm-*`) for every caller except dom0. A qube allowed to set its own `tag-created-vm-with` feature could still get them onto every qube it created, because `on_tag_add()` copied the feature value without a check. Now `on_tag_add()` skips protected tags, with a warning in the new qube's log, unless the creator is dom0.

This is a consistency fix, not a cross-qube attack (I closed #11317 as not planned): the creator must already be allowed to create qubes and set that feature on itself.

The check looks at who creates the new qube rather than who set the feature, so dom0-configured `tag-created-vm-with` on a management qube also skips protected tags (use `set-created-guivm` for GuiVM assignment). Other tags in the feature are still added.

The new test fails before the change (the mgmt-created qube gets all four protected tags) and passes after; for dom0 nothing changes. pylint, `black -l 80` and mypy report nothing new, and in-process coverage hits every added statement. `qubes.tests.ext_admin` and `api_admin` give the same results as on main otherwise. It merges cleanly with every open PR that still applies to main.

On release4.3, `admin.vm.tag.Set` protects only `created-by-*` and there is no `PROTECTED_TAG_PREFIXES`, so the commit does not cherry-pick; a backport would filter that prefix only.

Related to QubesOS/qubes-issues#11317

Tested end to end on a bare-metal Qubes OS 4.3.2 machine (Xen 4.19.6) with the whole `main` qubes-core-dom0 built as an RPM: `d6f47cb4` (merge base) before, this PR's head `a25d39c9` after. A management qube with `tag-created-vm-with = "e2e-l1-normal created-by-dom0 guivm-… audiovm-… relayvm-…"` created a qube through `admin.vm.Create.AppVM`: before, the new qube got all five tags; with this PR it got only `e2e-l1-normal`, and qubesd logged one "Not adding protected tag" warning per skipped tag. A qube created by dom0 with the feature set on dom0 still gets the protected tag in both runs. Raw log and traces: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/README.md


```text
[09:27:10] [before] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:12] [before] qvm-tags e2e-l1-child: audiovm-dom0 audiovm-e2e-l1-fake created-by-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 guivm-e2e-l1-fake relayvm-e2e-l1-fake 
[09:27:24] [after] qvm-tags e2e-l1-child: audiovm-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'created-by-dom0' from tag-created-vm-with of e2e-l1-mgmt
```

Full traces of the end-to-end runs (verbatim; lab host names removed):

How the RPMs were built, the versions and file hashes, and the restore of the stock packages afterwards: [build](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/traces/01-build-how-the-tested-packages-were-made.txt), [setup](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/traces/02-setup-versions-and-stock-file-hashes.txt), [restore](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/traces/05-restore-of-the-stock-packages-and-final-check.txt).


<details><summary>Before run: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm</summary>

```text
[09:27:06] ##### ARM before: pkgs/rpms/l1d6f47cb4/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
[09:27:06] installing qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
Cleaning up / removing...
qubes-core-dom0-4.3.53-1.fc41         ########################################
[09:27:10] now: qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch; qubesd=active qmemman=active
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
59d070d6e06b887c1585e3f9aa8fb514d1696b24e3ede422f2a6db38ebe517ef /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
cbb37854df3913a1b0f29581e94e92464e193fafbb8160d98133ed1cd3cbaacc /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
bb69e732a4b4f12f7e5867aae5eb2a732d50cfb4016c2745ddbd40852cb610f0 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
992401a17c7bb3de8e88e958744e77b24ef91d69df1d1608bc507574dfc09944 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[09:27:10] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:10] [before] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:12] [before] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:12] [before] qvm-tags e2e-l1-child: audiovm-dom0 audiovm-e2e-l1-fake created-by-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 guivm-e2e-l1-fake relayvm-e2e-l1-fake 
[09:27:12] [before] qubesd journal:
INFO vm.AppVM.e2e-l1-child[434882]: Creating directory: /var/lib/qubes/appvms/e2e-l1-child
INFO appmenus[434882]: Updating appmenus for 'e2e-l1-child' in 'dom0'
INFO appmenus[434882]: Updating appmenus for 'e2e-l1-child' in 'dom0'
[09:27:14] [before] removed e2e-l1-child: qvm-check: e2e-l1-child: non-existent!
[09:27:14] [before] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:14] dom0 tag-created-vm-with before: ''
[09:27:15] [before] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:18] dom0 tag-created-vm-with after: ''
[09:27:18] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:27:18] ##### ARM before done
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/traces/03-before-run-qubes-core-dom0-4-4-1-1-l1d6f47cb4-fc41.txt

</details>

<details><summary>After run: qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm</summary>

```text
[09:27:18] ##### ARM after: pkgs/rpms/l1pr1010/qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm
[09:27:18] installing qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch.rpm
qubes-core-dom0-4.4.1-1.l1pr1010.fc41 ########################################
Cleaning up / removing...
qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc4########################################
[09:27:22] now: qubes-core-dom0-4.4.1-1.l1pr1010.fc41.noarch; qubesd=active qmemman=active
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774 /usr/lib/python3.13/site-packages/qubes/api/admin.py
64f763284dcac54934937ca2090593ed967064f7c1b88b31509630722e771afc /usr/lib/python3.13/site-packages/qubes/ext/admin.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a /usr/lib/python3.13/site-packages/qubes/ext/audio.py
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf /usr/lib/python3.13/site-packages/qubes/ext/gui.py
0ecaffe71a3720ae87619bd20146a100c8497b22740783da0b78a57ed3ce6411 /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py
404d7f77a6586c0f3a621c0ee460a3c4b3a4957423e29bcc5038e8f4aead1e22 /usr/lib/python3.13/site-packages/qubes/tarwriter.py
cbb37854df3913a1b0f29581e94e92464e193fafbb8160d98133ed1cd3cbaacc /usr/lib/python3.13/site-packages/qubes/tests/tarwriter.py
ee7d4d9554b9e9a4b49b00ae9d04e982b3c930c70ac21382339c5ba0cc3e12d7 /usr/lib/python3.13/site-packages/qubes/tests/vm/dispvm.py
bb69e732a4b4f12f7e5867aae5eb2a732d50cfb4016c2745ddbd40852cb610f0 /usr/lib/python3.13/site-packages/qubes/tests/vm/qubesvm.py
fc870b8567198c5b23341660b9ec6a08bf92367577490c7460ea328a22401b49 /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py
322ab39445196b40e2ddf02b19d11f266353099f059921996cdbc9f65e8e5c58 /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py
992401a17c7bb3de8e88e958744e77b24ef91d69df1d1608bc507574dfc09944 /usr/lib/python3.13/site-packages/qubes/vm/qubesvm.py
[09:27:22] policy file /etc/qubes/policy.d/30-e2e-l1.policy: admin.vm.Create.AppVM * e2e-l1-mgmt dom0 allow target=dom0
[09:27:22] [after] e2e-l1-mgmt tag-created-vm-with = 'e2e-l1-normal created-by-dom0 guivm-e2e-l1-fake audiovm-e2e-l1-fake relayvm-e2e-l1-fake'
[09:27:23] [after] e2e-l1-mgmt: admin.vm.Create.AppVM+fedora-44-xfce name=e2e-l1-child => rc=0 out=0| err=
[09:27:24] [after] qvm-tags e2e-l1-child: audiovm-dom0 created-by-e2e-l1-mgmt e2e-l1-normal guivm-dom0 
[09:27:24] [after] qubesd journal:
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'created-by-dom0' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'guivm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'audiovm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
WARNING vm.AppVM.e2e-l1-child[436553]: Not adding protected tag 'relayvm-e2e-l1-fake' from tag-created-vm-with of e2e-l1-mgmt
INFO vm.AppVM.e2e-l1-child[436553]: Creating directory: /var/lib/qubes/appvms/e2e-l1-child
INFO appmenus[436553]: Updating appmenus for 'e2e-l1-child' in 'dom0'
INFO appmenus[436553]: Updating appmenus for 'e2e-l1-child' in 'dom0'
[09:27:26] [after] removed e2e-l1-child: qvm-check: e2e-l1-child: non-existent!
[09:27:26] [after] regression: dom0 creates a qube while dom0 has tag-created-vm-with set
[09:27:26] dom0 tag-created-vm-with before: ''
[09:27:27] [after] qvm-tags e2e-l1-child2 (created by dom0): audiovm-dom0 created-by-dom0 e2e-l1-normal guivm-dom0 relayvm-e2e-l1-fake 
[09:27:30] dom0 tag-created-vm-with after: ''
[09:27:30] policy file removed: ls: cannot access '/etc/qubes/policy.d/30-e2e-l1.policy': No such file or directory
[09:27:30] ##### ARM after done
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d07a6fff5845e1643a8eeefe3cc0a09d43544d24/proofs/QubesOS__qubes-core-admin__1010/traces/04-after-run-qubes-core-dom0-4-4-1-1-l1pr1010-fc41-no.txt

</details>


Written with AI assistance.
