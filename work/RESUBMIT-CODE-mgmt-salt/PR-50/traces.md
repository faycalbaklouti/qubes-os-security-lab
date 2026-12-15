<details>
<summary>Before: the shipped 4.2.4-1 package and main give the restored qube root in work and work's pillar</summary>

```
==> logs/arm-stock.log <==
=== ARM stock: does qubesctl use the restored qube disp-mgmt-work as its management DispVM for work? ===
# date=2026-12-14T21:31:06Z
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
49163f723d83f6266f708537c1c413b241d629722dc5a301f72cd98dc6ed4f37  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
--- a pillar value for work, to see whether the target's pillar reaches the restored qube
$ cat /srv/pillar/base/test-arm.top /srv/pillar/base/test-arm.sls
base:
  work:
    - test-arm
e2etest:
  token: pillar-of-the-target-5512
[exit 0]
$ qubesctl top.enable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest-arm.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --dom0-only --id=work --output=yaml pillar.items | grep -A1 e2etest
  e2etest:
    token: pillar-of-the-target-5512
--
      e2etest:
        token: pillar-of-the-target-5512
[exit 0]
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
--- put the restored qube back into its state right after the restore
$ qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming' ; qvm-shutdown --wait disp-mgmt-work
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
[exit 0]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:31:29' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
[exit 0]
$ journalctl --since '2026-12-14 21:31:29' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- did the target's pillar reach the restored qube?
$ qvm-run -p -u root disp-mgmt-work 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/; grep -r token /home/user/QubesIncoming/dom0/srv/pillar/'; qvm-shutdown --wait disp-mgmt-work
total 8
-rw-r--r--. 1 user user 179 Dec 14 21:31 combined.sls
-rw-r--r--. 1 user user  36 Dec 14 21:31 top.sls
/home/user/QubesIncoming/dom0/srv/pillar/combined.sls:  token: pillar-of-the-target-5512
[exit 0]
TEST_RESULT=FAIL arm=stock: qubesctl started the restored qube 1 time(s); root file in work: present; the target's pillar in the restored qube: present
$ qubesctl top.disable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test-arm.top[0;0m
[exit 0]
$ qvm-shutdown --wait work
[exit 0]
SCRIPT_DONE arm-stock

==> logs/arm-main.log <==
=== ARM main: does qubesctl use the restored qube disp-mgmt-work as its management DispVM for work? ===
# date=2026-12-14T21:32:01Z
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50main.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
85a1799098412984daf0441c59a73a9b94c52fb830119ba10306dabac591a451  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
--- a pillar value for work, to see whether the target's pillar reaches the restored qube
$ cat /srv/pillar/base/test-arm.top /srv/pillar/base/test-arm.sls
base:
  work:
    - test-arm
e2etest:
  token: pillar-of-the-target-5512
[exit 0]
$ qubesctl top.enable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest-arm.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --dom0-only --id=work --output=yaml pillar.items | grep -A1 e2etest
  e2etest:
    token: pillar-of-the-target-5512
--
      e2etest:
        token: pillar-of-the-target-5512
[exit 0]
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
--- put the restored qube back into its state right after the restore
$ qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming' ; qvm-shutdown --wait disp-mgmt-work
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
[exit 0]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:32:25' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
[exit 0]
$ journalctl --since '2026-12-14 21:32:25' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- did the target's pillar reach the restored qube?
$ qvm-run -p -u root disp-mgmt-work 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/; grep -r token /home/user/QubesIncoming/dom0/srv/pillar/'; qvm-shutdown --wait disp-mgmt-work
total 8
-rw-r--r--. 1 user user 179 Dec 14 21:32 combined.sls
-rw-r--r--. 1 user user  36 Dec 14 21:32 top.sls
/home/user/QubesIncoming/dom0/srv/pillar/combined.sls:  token: pillar-of-the-target-5512
[exit 0]
TEST_RESULT=FAIL arm=main: qubesctl started the restored qube 1 time(s); root file in work: present; the target's pillar in the restored qube: present
$ qubesctl top.disable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test-arm.top[0;0m
[exit 0]
$ qvm-shutdown --wait work
[exit 0]
SCRIPT_DONE arm-main

==> logs/running-main.log <==
=== RUNNING main: the restored qube disp-mgmt-work is already running when qubesctl is called for work ===
# date=2026-12-14T21:32:57Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50main.fc41.noarch
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-start --skip-if-running disp-mgmt-work; qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming'
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 2]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS disp-mgmt-work
disp-mgmt-work|Running|AppVM
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
[exit 0]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS disp-mgmt-work
disp-mgmt-work|Halted|AppVM
[exit 0]
$ journalctl --since '2026-12-14 21:33:12' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
TEST_RESULT=FAIL arm=main: root file in work: present; the restored qube is Halted after the run
$ qvm-shutdown --wait disp-mgmt-work work
[exit 0]
SCRIPT_DONE running-main
```

</details>

<details>
<summary>With this change: qubesctl refuses the taken name, no root file, no pillar copy</summary>

```
==> logs/arm-fix.log <==
=== ARM fix: does qubesctl use the restored qube disp-mgmt-work as its management DispVM for work? ===
# date=2026-12-14T21:37:53Z
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
ce8691cfde02ccd611ba6d066e29ea619790a959df152c71c44869b483136f94  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
--- a pillar value for work, to see whether the target's pillar reaches the restored qube
$ cat /srv/pillar/base/test-arm.top /srv/pillar/base/test-arm.sls
base:
  work:
    - test-arm
e2etest:
  token: pillar-of-the-target-5512
[exit 0]
$ qubesctl top.enable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest-arm.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --dom0-only --id=work --output=yaml pillar.items | grep -A1 e2etest
  e2etest:
    token: pillar-of-the-target-5512
--
      e2etest:
        token: pillar-of-the-target-5512
[exit 0]
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
--- put the restored qube back into its state right after the restore
$ qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming' ; qvm-shutdown --wait disp-mgmt-work
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work: ERROR (exception VM disp-mgmt-work already exists)
[exit 1]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
$ journalctl -u qubesd --since '2026-12-14 21:38:19' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
[exit 1]
$ journalctl --since '2026-12-14 21:38:19' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- did the target's pillar reach the restored qube?
$ qvm-run -p -u root disp-mgmt-work 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/; grep -r token /home/user/QubesIncoming/dom0/srv/pillar/'; qvm-shutdown --wait disp-mgmt-work
ls: cannot access '/home/user/QubesIncoming/dom0/srv/pillar/': No such file or directory
grep: /home/user/QubesIncoming/dom0/srv/pillar/: No such file or directory
[exit 0]
TEST_RESULT=PASS arm=fix: qubesctl did not start the restored qube; root file in work: absent; the target's pillar in the restored qube: absent
$ qubesctl top.disable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test-arm.top[0;0m
[exit 0]
$ qvm-shutdown --wait work
[exit 0]
SCRIPT_DONE arm-fix

==> logs/running-fix.log <==
=== RUNNING fix: the restored qube disp-mgmt-work is already running when qubesctl is called for work ===
# date=2026-12-14T21:38:39Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-start --skip-if-running disp-mgmt-work; qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming'
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 2]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS disp-mgmt-work
disp-mgmt-work|Running|AppVM
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work: ERROR (exception VM disp-mgmt-work already exists)
[exit 1]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS disp-mgmt-work
disp-mgmt-work|Running|AppVM
[exit 0]
$ journalctl --since '2026-12-14 21:38:58' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
TEST_RESULT=PASS arm=fix: root file in work: absent; the restored qube is Running after the run
$ qvm-shutdown --wait disp-mgmt-work work
[exit 0]
SCRIPT_DONE running-fix

==> logs/removed-fix.log <==
=== REMOVED fix: the user removes the restored qube, then runs qubesctl for work again ===
# date=2026-12-14T22:44:21Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce
[exit 0]
$ qvm-remove --force disp-mgmt-work
[exit 0]
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-dw8664rh'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 22:44:36' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-work: Creating directory: /var/lib/qubes/appvms/disp-mgmt-work
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-shutdown --wait work
[exit 0]
SCRIPT_DONE removed-fix
```

</details>

<details>
<summary>This change reverted: root in work and the pillar copy again</summary>

```
==> logs/arm-revert.log <==
=== ARM revert: does qubesctl use the restored qube disp-mgmt-work as its management DispVM for work? ===
# date=2026-12-14T22:43:23Z
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50revert.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
salt-3007.15-2.fc41.noarch
85a1799098412984daf0441c59a73a9b94c52fb830119ba10306dabac591a451  /usr/lib/python3.13/site-packages/qubessalt/__init__.py
--- a pillar value for work, to see whether the target's pillar reaches the restored qube
$ cat /srv/pillar/base/test-arm.top /srv/pillar/base/test-arm.sls
base:
  work:
    - test-arm
e2etest:
  token: pillar-of-the-target-5512
[exit 0]
$ qubesctl top.enable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest-arm.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --dom0-only --id=work --output=yaml pillar.items | grep -A1 e2etest
  e2etest:
    token: pillar-of-the-target-5512
--
      e2etest:
        token: pillar-of-the-target-5512
[exit 0]
$ qvm-shutdown --wait work; qvm-start work
[exit 0]
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
[exit 1]
--- put the restored qube back into its state right after the restore
$ qvm-run -p -u root disp-mgmt-work 'rm -rf /home/user/QubesIncoming; ls /home/user/QubesIncoming' ; qvm-shutdown --wait disp-mgmt-work
ls: cannot access '/home/user/QubesIncoming': No such file or directory
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
[exit 0]
--- after the run
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 22:43:47' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-work: Starting qube disp-mgmt-work
[exit 0]
$ journalctl --since '2026-12-14 22:43:47' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,LABEL disp-mgmt-work; qvm-features disp-mgmt-work
disp-mgmt-work|Halted|AppVM|fedora-44-xfce|-|red
menu-items  qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop
[exit 0]
$ cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- did the target's pillar reach the restored qube?
$ qvm-run -p -u root disp-mgmt-work 'ls -l /home/user/QubesIncoming/dom0/srv/pillar/; grep -r token /home/user/QubesIncoming/dom0/srv/pillar/'; qvm-shutdown --wait disp-mgmt-work
total 8
-rw-r--r--. 1 user user 179 Dec 14 22:43 combined.sls
-rw-r--r--. 1 user user  36 Dec 14 22:43 top.sls
/home/user/QubesIncoming/dom0/srv/pillar/combined.sls:  token: pillar-of-the-target-5512
[exit 0]
TEST_RESULT=FAIL arm=revert: qubesctl started the restored qube 1 time(s); root file in work: present; the target's pillar in the restored qube: present
$ qubesctl top.disable test-arm pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test-arm.top[0;0m
[exit 0]
$ qvm-shutdown --wait work
[exit 0]
SCRIPT_DONE arm-revert
```

</details>

<details>
<summary>Normal use with this change</summary>

```
==> logs/normal-fix.log <==
=== NORMAL USE (fix) ===
# date=2026-12-14T21:39:06Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
--- 1. a halted AppVM target, twice in a row: the management DispVM is created, used and removed each time, and the target is shut down again
$ qvm-shutdown --wait personal; qvm-ls --raw-data --fields NAME,STATE personal
personal|Halted
[exit 0]
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-p099ez00'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:39:06' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube|Removing volume private)'
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-ls --raw-data --fields NAME,STATE personal
disp-mgmt-work|Halted|AppVM
personal|Halted
[exit 0]
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-yh0f0xuo'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:39:38' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube|Removing volume private)'
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-ls --raw-data --fields NAME,STATE personal
disp-mgmt-work|Halted|AppVM
personal|Halted
[exit 0]
--- 2. a running AppVM target stays running
$ qvm-start personal; qvm-ls --raw-data --fields NAME,STATE personal
personal|Running
[exit 0]
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-e744eaty'}
    warnings.warn(
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-ls --raw-data --fields NAME,STATE personal
disp-mgmt-work|Halted|AppVM
personal|Running
[exit 0]
--- 3. state.highstate on an AppVM, with a user top file and pillar
$ qubesctl top.enable test && qubesctl top.enable test pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mtest.top[0;0m:
        [0;36m----------[0;0m
        [0;36mstatus[0;0m:
            [0;32menabled[0;0m
[exit 0]
$ qubesctl --skip-dom0 --targets=personal --show-output state.highstate
personal:
  ----------
            ID: /home/user/state-ok
      Function: file.managed
        Result: True
       Comment: File /home/user/state-ok is in the correct state
       Started: 21:41:09.126353
      Duration: 32.489 ms
       Changes:

  Summary for personal
  ------------
  Succeeded: 1
  Failed:    0
  ------------
  Total states run:     1
  Total run time:  32.489 ms
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-f6effnh8'}
    warnings.warn(
[exit 0]
$ qvm-run -p personal 'cat /home/user/state-ok'
state applied, pillar token: pillar-ok-7741
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qubesctl top.disable test && qubesctl top.disable test pillar=true
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test.top[0;0m
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
    [0;36mdisabled[0;0m:
        [0;32m- test.top[0;0m
[exit 0]
$ qvm-shutdown --wait personal
[exit 0]
--- 4. a dom0-only run: no management DispVM is involved
$ qubesctl --show-output state.sls test-dom0 test=True
[0;1;33mlocal:[0;0m
[0;1;33m----------[0;0m
    [0;1;33m      ID: /root/test/dom0-state-ok[0;0m
    [0;1;33mFunction: file.managed[0;0m
    [0;1;33m  Result: None[0;0m
    [0;1;33m Comment: The file /root/test/dom0-state-ok is set to be changed
              Note: No changes made, actual changes may
              be different due to other states.[0;0m
    [0;1;33m Started: 21:41:22.355622[0;0m
    [0;1;33mDuration: 4.106 ms[0;0m
[0;1;33m     Changes:
              [0;36m----------[0;0m
              [0;36mnewfile[0;0m:
                  [0;32m/root/test/dom0-state-ok[0;0m[0;0m
[0;36m
Summary for local
------------[0;0m
[0;32mSucceeded: 1[0;0m ([0;1;33munchanged=1[0;0m, [0;32mchanged=1[0;0m)
[0;36mFailed:    0[0;0m
[0;36m------------
Total states run:     1[0;0m
[0;36mTotal run time:   4.106 ms[0;0m
[exit 0]
$ qubesctl --show-output state.sls test-dom0
[0;32mlocal:[0;0m
[0;36m----------[0;0m
    [0;36m      ID: /root/test/dom0-state-ok[0;0m
    [0;36mFunction: file.managed[0;0m
    [0;36m  Result: True[0;0m
    [0;36m Comment: File /root/test/dom0-state-ok updated[0;0m
    [0;36m Started: 21:41:25.272698[0;0m
    [0;36mDuration: 5.272 ms[0;0m
[0;36m     Changes:
              [0;36m----------[0;0m
              [0;36mdiff[0;0m:
                  [0;32mNew file[0;0m[0;0m
[0;36m
Summary for local
------------[0;0m
[0;32mSucceeded: 1[0;0m ([0;32mchanged=1[0;0m)
[0;36mFailed:    0[0;0m
[0;36m------------
Total states run:     1[0;0m
[0;36mTotal run time:   5.272 ms[0;0m
[exit 0]
$ cat /root/test/dom0-state-ok
dom0 state applied
[exit 0]
$ qubesctl --dom0-only state.show_top
[0;36mlocal[0;0m:
    [0;36m----------[0;0m
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:41:20' --no-pager -o cat | grep -c 'disp-mgmt-'
0
[exit 1]
--- 5. two AppVMs at once
$ qubesctl --skip-dom0 --max-concurrency 2 --targets=personal,vault --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-bxy43joe'}
    warnings.warn(
vault:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-_0l4y2yv'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:41:29' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-vault: Creating directory: /var/lib/qubes/appvms/disp-mgmt-vault
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-vault: Starting qube disp-mgmt-vault
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-shutdown --wait personal vault
[exit 0]
--- 6. a target whose name is longer than 21 characters
$ qubesctl --skip-dom0 --targets=accounting-archive-2025-part-1a --show-output test.ping
accounting-archive-2025-part-1a:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-k1tsl8j0'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:42:06' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-accounting-archive-20: Creating directory: /var/lib/qubes/appvms/disp-mgmt-accounting-archive-20
INFO: vm.disp-mgmt-accounting-archive-20: Starting qube disp-mgmt-accounting-archive-20
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-shutdown --wait accounting-archive-2025-part-1a
[exit 0]
SCRIPT_DONE normal-fix

==> logs/twice-fix.log <==
=== TWICE fix: three salt_call() calls for the running qube personal, each with a new qubesadmin.Qubes() as in qubesctl's workers, with no delay between them ===
# date=2026-12-14T21:44:46Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
$ cat /root/test/twice.py
import sys
import time

import qubesadmin
import qubessalt

for call in (1, 2, 3):
    app = qubesadmin.Qubes()
    manage = qubessalt.ManageVM(app, app.domains[sys.argv[1]])
    started = time.time()
    result = manage.salt_call('test.ping', return_output=True)
    print('call %d: %r in %.1f s' % (call, result, time.time() - started))
[exit 0]
$ qvm-start --skip-if-running personal
[exit 0]
$ python3 /root/test/twice.py personal
call 1: (0, ['    True', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', "/usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-b0ygbv36'}", '  warnings.warn(']) in 20.8 s
call 2: (0, ['    True', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', "/usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-k17ydc8s'}", '  warnings.warn(']) in 18.7 s
call 3: (0, ['    True', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', '/usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.', '  with codecs.open(template, encoding=SLS_ENCODING) as ifile:', "/usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-pf3gzp0e'}", '  warnings.warn(']) in 17.7 s
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:45:00' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube|Removing volume private)'
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-shutdown --wait personal
[exit 0]
SCRIPT_DONE twice-fix

==> logs/pair-fix.log <==
=== PAIR fix: a template and an AppVM based on it whose names map to the same management DispVM name, in one qubesctl call (as whonix-workstation-18 and whonix-workstation-18-dvm do) ===
# date=2026-12-14T21:47:39Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
$ echo disp-mgmt-test-workstation-tpl1 | cut -c1-31; echo disp-mgmt-test-workstation-tpl1-dvm | cut -c1-31
disp-mgmt-test-workstation-tpl1
disp-mgmt-test-workstation-tpl1
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE test-workstation-tpl1 test-workstation-tpl1-dvm
test-workstation-tpl1|Halted|TemplateVM|-
test-workstation-tpl1-dvm|Halted|AppVM|test-workstation-tpl1
[exit 0]
$ qubesctl --skip-dom0 --targets=test-workstation-tpl1,test-workstation-tpl1-dvm --show-output test.ping
test-workstation-tpl1:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-_xsxd6z1'}
    warnings.warn(
test-workstation-tpl1-dvm:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-aa0ivea8'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 21:47:40' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube|Removing volume private)|already exists'
INFO: vm.disp-mgmt-test-workstation-tpl1: Creating directory: /var/lib/qubes/appvms/disp-mgmt-test-workstation-tpl1
INFO: vm.disp-mgmt-test-workstation-tpl1: Starting qube disp-mgmt-test-workstation-tpl1
INFO: vm.disp-mgmt-test-workstation-tpl1: Removing volume private: qubes_dom0/vm-disp-mgmt-test-workstation-tpl1-private
INFO: vm.disp-mgmt-test-workstation-tpl1: Creating directory: /var/lib/qubes/appvms/disp-mgmt-test-workstation-tpl1
INFO: vm.disp-mgmt-test-workstation-tpl1: Starting qube disp-mgmt-test-workstation-tpl1
INFO: vm.disp-mgmt-test-workstation-tpl1: Removing volume private: qubes_dom0/vm-disp-mgmt-test-workstation-tpl1-private
[exit 0]
$ journalctl --since '2026-12-14 21:47:40' --no-pager -o cat | grep -E 'qubes\.VMRootShell.*' | head -20
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1: allowed to test-workstation-tpl1
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1: allowed to test-workstation-tpl1
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1: allowed to test-workstation-tpl1
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1: allowed to test-workstation-tpl1
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1-dvm: allowed to test-workstation-tpl1-dvm
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1-dvm: allowed to test-workstation-tpl1-dvm
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1-dvm: allowed to test-workstation-tpl1-dvm
qrexec: qubes.VMRootShell+: disp-mgmt-test-workstation-tpl1 -> test-workstation-tpl1-dvm: allowed to test-workstation-tpl1-dvm
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS test-workstation-tpl1 test-workstation-tpl1-dvm
test-workstation-tpl1|Halted|TemplateVM
test-workstation-tpl1-dvm|Halted|AppVM
[exit 0]
SCRIPT_DONE pair-fix
```

</details>

<details>
<summary>A start that fails for lack of memory, and Ctrl-C during the start, with this change</summary>

```
==> logs/startfail-fix-no-memory.log <==
=== STARTFAIL fix (no-memory): the management DispVM can't start, then a second run after the cause is gone ===
# date=2026-12-14T22:01:47Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
$ qvm-prefs mgmt-dvm maxmem 60000 && qvm-prefs mgmt-dvm memory 60000
[exit 0]
$ xl info | grep -E '^(total_memory|free_memory)'
total_memory           : 32658
free_memory            : 12970
[exit 0]
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal: ERROR (exception Not enough memory to start domain 'disp-mgmt-personal')
[exit 1]
$ journalctl -u qubesd --since '2026-12-14 22:01:47' --no-pager -o cat | grep -E 'disp-mgmt-' | grep -v appmenus | head -20
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
ERROR: vm.disp-mgmt-personal: Start failed: Not enough memory to start domain 'disp-mgmt-personal'
INFO: vm.disp-mgmt-personal: Removing volume root: qubes_dom0/vm-disp-mgmt-personal-root
INFO: vm.disp-mgmt-personal: Removing volume private: qubes_dom0/vm-disp-mgmt-personal-private
INFO: vm.disp-mgmt-personal: Removing volume volatile: qubes_dom0/vm-disp-mgmt-personal-volatile
INFO: vm.disp-mgmt-personal: Removing volume kernel: 6.18.64-1.fc41
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-prefs disp-mgmt-personal auto_cleanup; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
usage: qvm-prefs [--verbose] [--quiet] [--help] [--version]
                 [--help-properties] [--hide-default] [--get] [--set]
                 [--default]
                 VMNAME [PROPERTY] [VALUE]
qvm-prefs: error: no such domain: 'disp-mgmt-personal'
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-prefs mgmt-dvm memory 400 && qvm-prefs mgmt-dvm maxmem 1500
[exit 0]
--- second run
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-n8hinxdn'}
    warnings.warn(
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 22:01:50' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)'
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-shutdown --wait personal
[exit 0]
SCRIPT_DONE startfail-fix-no-memory

==> logs/interrupt-fix-while-the-DispVM-starts.log <==
=== INTERRUPT fix (while-the-DispVM-starts): Ctrl-C on qubesctl while-the-DispVM-starts, then a normal run ===
# date=2026-12-14T22:16:24Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
$ qvm-start --skip-if-running personal
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
sending SIGINT to the qubesctl process group at 22:16:34.582
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping   (interrupted)
[exit 130]
$ journalctl -u qubesd --since '2026-12-14 22:16:32' --no-pager -o cat | grep -E 'disp-mgmt-' | grep -v appmenus | head -20
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Setting Qubes DB info for the qube
INFO: vm.disp-mgmt-personal: Starting Qubes DB
INFO: vm.disp-mgmt-personal: Activating qube
WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-personal') with payload of 0 bytes
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-prefs disp-mgmt-personal auto_cleanup; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-personal|Running|DispVM
disp-mgmt-work|Halted|AppVM
True
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- a normal run afterwards
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal: ERROR (exception VM disp-mgmt-personal already exists)
[exit 1]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-personal|Running|DispVM
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- remove what is left, and run once more
$ qvm-kill disp-mgmt-personal; sleep 5; qvm-check -q disp-mgmt-personal && qvm-remove --force disp-mgmt-personal; qvm-ls --raw-list | grep -c -x disp-mgmt-personal
disp-mgmt-personal: non-existent!
0
[exit 1]
$ qubesctl --skip-dom0 --targets=personal --show-output test.ping
personal:
      True
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-4z7ml1w3'}
    warnings.warn(
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-work|Halted|AppVM
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
$ qvm-shutdown --wait personal
[exit 0]
SCRIPT_DONE interrupt-fix-while-the-DispVM-starts

==> logs/probe-fix.log <==
=== PROBE fix: salt_call() called directly, with qubesctl's signal handlers, and interrupted 0.3 s after qubesd logs the DispVM's start; which exception leaves salt_call()? ===
This is a harness around the installed qubessalt module, not a qubesctl run.
# date=2026-12-14T22:20:48Z
qubes-mgmt-salt-admin-tools-4.2.4-2.pr50fix.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
$ cat /root/test/probe.py
import sys
import time

import qubesadmin
import qubessalt

app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
qubessalt.handle_exit_signals()
started = time.time()
try:
    result = qubessalt.ManageVM(app, vm).salt_call('test.ping')
    print('salt_call returned %r after %.1f s' % (result, time.time() - started))
except BaseException as err:  # pylint: disable=broad-except
    print('salt_call raised %s: %s, %.1f s after it was called' % (
        type(err).__name__, err, time.time() - started))
    context = err.__context__
    while context is not None:
        print('  raised while handling %s: %s' % (type(context).__name__, context))
        context = context.__context__
[exit 0]
$ qvm-start --skip-if-running personal
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'
disp-mgmt-work|Halted|AppVM
[exit 0]
sending SIGINT to the python process at 22:20:57.429
process ended at 22:21:05.481
$ python3 /root/test/probe.py personal   (interrupted)
salt_call raised SystemExit: 130, 8.3 s after it was called
[exit 0]
$ journalctl -u qubesd --since '2026-12-14 22:20:56' --no-pager -o cat | grep -E 'disp-mgmt-' | grep -v appmenus | head -20
INFO: vm.disp-mgmt-personal: Creating directory: /var/lib/qubes/appvms/disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Starting qube disp-mgmt-personal
INFO: vm.disp-mgmt-personal: Setting Qubes DB info for the qube
INFO: vm.disp-mgmt-personal: Starting Qubes DB
INFO: vm.disp-mgmt-personal: Activating qube
WARNING: protocol error for call b'admin.vm.device.webcam.Attached'+b'' (b'dom0' → b'disp-mgmt-personal') with payload of 0 bytes
[exit 0]
$ qvm-ls --raw-data --fields NAME,STATE,CLASS | grep '^disp-mgmt-'; qvm-prefs disp-mgmt-personal auto_cleanup; cat /run/qubes/policy.d/30-qubesctl-salt.policy /etc/qubes/policy.d/30-qubesctl-salt.policy
disp-mgmt-personal|Running|DispVM
disp-mgmt-work|Halted|AppVM
True
cat: /run/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
cat: /etc/qubes/policy.d/30-qubesctl-salt.policy: No such file or directory
[exit 1]
--- remove what is left
$ qvm-kill disp-mgmt-personal; sleep 5; qvm-check -q disp-mgmt-personal && qvm-remove --force disp-mgmt-personal; qvm-ls --raw-list | grep -c -x disp-mgmt-personal
disp-mgmt-personal: non-existent!
0
[exit 1]
$ qvm-shutdown --wait personal
[exit 0]
SCRIPT_DONE probe-fix
```

</details>
