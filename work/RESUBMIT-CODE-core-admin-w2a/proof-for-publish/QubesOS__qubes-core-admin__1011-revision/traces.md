<details><summary>Before: signed qubes-core-dom0 4.3.53</summary>

```text
### arm stock (full)  [2026-12-14T21:44:00Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 0

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-14T21:44:24Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-14T21:44:25Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
nftables in test-fw, rules for 10.137.77.33:  accept; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply
from work-clone: ping 10.137.0.16: reply
qubesd journal:
    INFO: vm.work-clone: Starting qube work-clone
    INFO: vm.work-clone: Starting Qubes DB
after removing the clone and setting the rule of work again:
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R1: the clone starts once the original is halted  [2026-12-14T21:44:47Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
work|Halted|test-fw|10.137.77.33 
$ qvm-start work-clone
qvm-start exit code: 0
work|Halted|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
from work-clone: ping 10.137.0.16: reply
$ qvm-start work
qvm-start exit code: 0
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### R5: two disposables of test-dvm at the same time (template_for_dispvms, manually set IP 10.137.77.44)  [2026-12-14T21:45:14Z]
first disposable: disp2084|Running|10.137.77.44|test-dvm 
$ qvm-run --no-gui --dispvm=test-dvm 'echo second disposable runs'
second disposable runs
qvm-run exit code: 0
disposables of test-dvm now: disp2084|Running|10.137.77.44|test-dvm 
qubesd journal:
disposables of test-dvm 5 s after killing the running ones: 

### R6a: two halted qubes with one manually set IP (10.137.77.55), both started before, started at the same moment  [2026-12-14T21:45:39Z]
==> /tmp/test-x.out <==
qvm-start pair-a exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-b exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 

### R2: a clone whose IP is reset to the automatic one runs beside the original  [2026-12-14T21:45:53Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.0.31
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.0.31 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R3: the same manually set IP behind another net qube  [2026-12-14T21:46:09Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.77.33 netvm=test-net
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-net|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R5b: preload-dispvm-max=2 on test-dvm, watched for 100 s  [2026-12-14T21:46:26Z]
t=20s preload list: 'disp3362 disp8199'; disposables of test-dvm: disp3362|Paused disp8199|Paused 
t=40s preload list: 'disp3362 disp8199'; disposables of test-dvm: disp3362|Paused disp8199|Paused 
t=60s preload list: 'disp3362 disp8199'; disposables of test-dvm: disp3362|Paused disp8199|Paused 
t=80s preload list: 'disp3362 disp8199'; disposables of test-dvm: disp3362|Paused disp8199|Paused 
t=100s preload list: 'disp3362 disp8199'; disposables of test-dvm: disp3362|Paused disp8199|Paused 
qubesd journal in that time: 0 'Start failed' lines, 1 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '2'
    INFO: vm.test-dvm: Preloading '2' qube(s)
disposables of test-dvm left: 0; preload list: ''

### R6b: two clones of pair-a that were never started, started at the same moment  [2026-12-14T21:48:21Z]
==> /tmp/test-x.out <==
qvm-start pair-a2 exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-a3 exit code: 0
pair-a2|Running|test-fw|10.137.77.55 pair-a3|Running|test-fw|10.137.77.55 

### R7: the private volume of pair-b before and after a start attempt while pair-a runs with the same IP  [2026-12-14T21:48:46Z]
$ qvm-start pair-a
qvm-start exit code: 0
$ qvm-start pair-b
qvm-start exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 
qvm-volume info pair-b:private, revisions before:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797284369-back
      1797284749-back
revisions after:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797284749-back
      1797284940-back
volume info changed

### end stock  [2026-12-14T21:49:15Z]
```

</details>

<details><summary>After: 4.3.53 rebuilt with the commit</summary>

```text
### arm patched (full)  [2026-12-14T21:49:24Z]
qubes-core-dom0-4.3.53-1.pr1011.fc41.noarch
5b48a6b5adaf5e822afee1ccc715ea552f0700b81e8a3d357a208ec33454e8be  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 1

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-14T21:49:27Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-14T21:49:28Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
$ qvm-start work-clone
Error: Another running qube on test-fw has the same IP address
qvm-start exit code: 1
work|Running|test-fw|10.137.77.33 work-clone|Halted|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply
qubesd journal:
    INFO: vm.work-clone: Starting qube work-clone
    ERROR: vm.work-clone: Start failed: Another running qube on test-fw has the same IP address
after removing the clone and setting the rule of work again:
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R1: the clone starts once the original is halted  [2026-12-14T21:49:39Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
work|Halted|test-fw|10.137.77.33 
$ qvm-start work-clone
qvm-start exit code: 0
work|Halted|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
from work-clone: ping 10.137.0.16: reply
$ qvm-start work
qvm-start exit code: 0
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### R5: two disposables of test-dvm at the same time (template_for_dispvms, manually set IP 10.137.77.44)  [2026-12-14T21:50:05Z]
first disposable: disp8360|Running|10.137.77.44|test-dvm 
$ qvm-run --no-gui --dispvm=test-dvm 'echo second disposable runs'
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp4432'
qvm-run exit code: 1
disposables of test-dvm now: disp4432|Halted|10.137.77.44|test-dvm disp8360|Running|10.137.77.44|test-dvm 
qubesd journal:
    ERROR: vm.disp4432: Start failed: Another running qube on test-fw has the same IP address
disposables of test-dvm 5 s after killing the running ones: disp4432|Halted 

### R6a: two halted qubes with one manually set IP (10.137.77.55), both started before, started at the same moment  [2026-12-14T21:50:22Z]
==> /tmp/test-x.out <==
qvm-start pair-a exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-b exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 

### R2: a clone whose IP is reset to the automatic one runs beside the original  [2026-12-14T21:50:37Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.0.31
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.0.31 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R3: the same manually set IP behind another net qube  [2026-12-14T21:50:53Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.77.33 netvm=test-net
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-net|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R5b: preload-dispvm-max=2 on test-dvm, watched for 100 s  [2026-12-14T21:51:09Z]
t=20s preload list: 'disp5018 disp4224'; disposables of test-dvm: disp4224|Paused disp5018|Paused 
t=40s preload list: 'disp5018 disp4224'; disposables of test-dvm: disp4224|Paused disp5018|Paused 
t=60s preload list: 'disp5018 disp4224'; disposables of test-dvm: disp4224|Paused disp5018|Paused 
t=80s preload list: 'disp5018 disp4224'; disposables of test-dvm: disp4224|Paused disp5018|Paused 
t=100s preload list: 'disp5018 disp4224'; disposables of test-dvm: disp4224|Paused disp5018|Paused 
qubesd journal in that time: 0 'Start failed' lines, 1 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '2'
    INFO: vm.test-dvm: Preloading '2' qube(s)
disposables of test-dvm left: 0; preload list: ''

### R6b: two clones of pair-a that were never started, started at the same moment  [2026-12-14T21:53:04Z]
==> /tmp/test-x.out <==
qvm-start pair-a2 exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-a3 exit code: 0
pair-a2|Running|test-fw|10.137.77.55 pair-a3|Running|test-fw|10.137.77.55 

### R7: the private volume of pair-b before and after a start attempt while pair-a runs with the same IP  [2026-12-14T21:53:28Z]
$ qvm-start pair-a
qvm-start exit code: 0
$ qvm-start pair-b
Error: Another running qube on test-fw has the same IP address
qvm-start exit code: 1
pair-a|Running|test-fw|10.137.77.55 pair-b|Halted|test-fw|10.137.77.55 
qvm-volume info pair-b:private, revisions before:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797284940-back
      1797285032-back
revisions after:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797284940-back
      1797285032-back
volume info unchanged

### end patched  [2026-12-14T21:53:48Z]
```

</details>

<details><summary>After the revert: signed qubes-core-dom0 4.3.53 again</summary>

```text
### arm reverted (core)  [2026-12-14T21:53:57Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 0

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-14T21:54:01Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-14T21:54:01Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=accept
nftables in test-fw, rules for 10.137.77.33:  accept; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply
from work-clone: ping 10.137.0.16: reply
qubesd journal:
    INFO: vm.work-clone: Starting qube work-clone
    INFO: vm.work-clone: Starting Qubes DB
after removing the clone and setting the rule of work again:
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### end reverted  [2026-12-14T21:54:26Z]
```

</details>

<details><summary>Unit test on main: with the commit, without it, and with single conditions removed</summary>

```text
commit under test: 39d534652dfdd28f9a80beea9554770571037a8c (tree 0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a) on origin/main a9419362
--- arm 2, fix: the branch
    14 passed, 1 skipped, 1 warning in 0.76s
--- arm 1, base: the tests of the branch on origin/main's qubes/vm/mix/net.py
    >               with self.assertRaises(qubes.exc.QubesVMError):
    E               AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.65s
--- arm 3, reverted: git revert of the commit, tests kept
    >               with self.assertRaises(qubes.exc.QubesVMError):
    E               AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.72s
--- mutation: the qube being started is not skipped
    >           vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: Another running qube on test-inst-netvm1 has the same IP address
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.76s
--- mutation: an unset IPv6 address is not ignored
    >           vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: Another running qube on test-inst-netvm1 has the same IP address
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.76s
--- mutation: IPv4 only
    >               with self.assertRaises(qubes.exc.QubesVMError):
    E               AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.69s
--- mutation: IPv6 only
    >               with self.assertRaises(qubes.exc.QubesVMError):
    E               AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.95s
--- mutation: halted qubes refused too
    >       vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: Another running qube on test-inst-netvm1 has the same IP address
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.88s
--- the branch again, unchanged
    14 passed, 1 skipped, 1 warning in 0.64s
```

</details>

<details><summary>CI's test and lint commands on main and on the branch</summary>

```text
# CI's commands, run on main (a9419362) and on the branch of QubesOS/qubes-core-admin#1011
# Container: Fedora 41, Python 3.13.9, pytest 8.3.4, python -m black, 26.12.0 (compiled: yes), pylint 4.2.0, mypy 1.16.0 (compiled: no). 14 Dec 2026, 20:17 to 20:30 UTC.
# The branch was at 8c8eced0 in this run. The commit that ships, 39d53465, has the same tree
# (0b14d66f31a8bc8c00b91d2e36c9c2d473f75d4a): only one sentence of its message changed afterwards.
# Commands, from .gitlab-ci.yml and the repository guide:
#   PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests            (checks:tests)
#   black -l80 --check --diff --extend-exclude artifacts/ qubes         (lint)
#   PYTHONPATH=test-packages:<qubes-core-qrexec> python3 -m pylint qubes (checks:pylint)
#   mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes (mypy)
# The 50 tests that fail or error on main are storage tests that the container cannot run (reflink pools on
# Btrfs, XFS and ext4, file volumes, initial pools). They fail the same way on the branch. No test fails on the
# branch that passes on main. The branch has one test more, and it passes.

## ./run-tests
===== main (a9419362) 2026-12-14T20:17:59Z
exit=1 14 failed, 1072 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 294.01s (0:04:54)
failed or errored: 50
===== pr1011 (8c8eced0) 2026-12-14T20:22:55Z
exit=1 14 failed, 1073 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 297.23s (0:04:57)
failed or errored: 50
===== only on pr1011 (not on main):
===== only on main (not on pr1011):

## black, pylint, mypy
===== main (a9419362) 2026-12-14T20:28:31Z
black exit=0 134 files would be left unchanged.
pylint exit=0 Your code has been rated at 10.00/10 messages: 0
mypy exit=0 Success: no issues found in 63 source files
===== pr1011 (8c8eced0) 2026-12-14T20:29:20Z
black exit=0 134 files would be left unchanged.
pylint exit=0 Your code has been rated at 10.00/10 messages: 0
mypy exit=0 qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
===== pylint messages only on pr1011 (not on main):
===== mypy messages only on pr1011 (not on main):
```

</details>
