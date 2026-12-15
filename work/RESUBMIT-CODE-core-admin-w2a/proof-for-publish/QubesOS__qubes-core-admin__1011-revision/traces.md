<details><summary>Before: signed qubes-core-dom0 4.3.53</summary>

```text
### arm stock (full)  [2026-12-15T14:24:11Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 0

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-15T14:24:35Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-15T14:24:35Z]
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

### R1: the clone starts once the original is halted  [2026-12-15T14:24:56Z]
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

### R5: two disposables of test-dvm at the same time (template_for_dispvms, manually set IP 10.137.77.44)  [2026-12-15T14:25:21Z]
first disposable: disp1504|Running|10.137.77.44|test-dvm 
$ qvm-run -p --no-gui --dispvm=test-dvm 'echo another disposable runs'
another disposable runs
qvm-run exit code: 0
$ qvm-run -p --no-gui --dispvm=test-dvm 'echo another disposable runs'
another disposable runs
qvm-run exit code: 0
disposables of test-dvm now: disp1504|Running|10.137.77.44|test-dvm 
qubesd journal:
disposables of test-dvm 5 s after killing the running ones: 

### R6a: two halted qubes with one manually set IP (10.137.77.55), both started before, started at the same moment  [2026-12-15T14:25:55Z]
==> /tmp/test-x.out <==
qvm-start pair-a exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-b exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 

### R2: a clone whose IP is reset to the automatic one runs beside the original  [2026-12-15T14:26:10Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.0.32
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.0.32 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R3: the same manually set IP behind another net qube  [2026-12-15T14:26:25Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.77.33 netvm=test-net
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-net|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R5b: preload-dispvm-max=2 on test-dvm, watched for 100 s  [2026-12-15T14:26:40Z]
t=20s preload list: 'disp5205 disp6143'; disposables of test-dvm: disp5205|Paused disp6143|Paused 
t=40s preload list: 'disp5205 disp6143'; disposables of test-dvm: disp5205|Paused disp6143|Paused 
t=60s preload list: 'disp5205 disp6143'; disposables of test-dvm: disp5205|Paused disp6143|Paused 
t=80s preload list: 'disp5205 disp6143'; disposables of test-dvm: disp5205|Paused disp6143|Paused 
t=100s preload list: 'disp5205 disp6143'; disposables of test-dvm: disp5205|Paused disp6143|Paused 
qubesd journal in that time: 0 'Start failed' lines, 1 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '2'
    INFO: vm.test-dvm: Preloading '2' qube(s)
disposables of test-dvm left: 0; preload list: ''

### R5c: preload-dispvm-max=1 on test-dvm, the preloaded disposable taken into use, the refill watched for 60 s  [2026-12-15T14:28:36Z]
before use: preload list 'disp3770'; disposables of test-dvm: disp3770|Paused|10.137.77.44 
$ qvm-run --no-gui --dispvm=test-dvm 'sleep 50'   (in the background)
t=10s preload list: 'disp6779'; disposables of test-dvm: disp3770|Running|10.137.77.44 disp6779|Transient|10.137.77.44 
t=20s preload list: 'disp6779'; disposables of test-dvm: disp3770|Running|10.137.77.44 disp6779|Paused|10.137.77.44 
t=30s preload list: 'disp6779'; disposables of test-dvm: disp3770|Running|10.137.77.44 disp6779|Paused|10.137.77.44 
t=40s preload list: 'disp6779'; disposables of test-dvm: disp3770|Running|10.137.77.44 disp6779|Paused|10.137.77.44 
t=50s preload list: 'disp6779'; disposables of test-dvm: disp6779|Paused|10.137.77.44 
t=60s preload list: 'disp6779'; disposables of test-dvm: disp6779|Paused|10.137.77.44 
qubesd journal in that time: 0 'Start failed' lines, 2 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '1'
    INFO: vm.test-dvm: Preloading '1' qube(s)
    INFO: Removing appmenus for 'disp3770' in 'dom0'
    INFO: vm.test-dvm: Removing qube(s) from preloaded list because qube was requested: 'disp3770'
    INFO: vm.test-dvm: Received preload event 'used' for dispvm 'disp3770' with a delay of 3.0 second(s)
    INFO: vm.test-dvm: Preloading '1' qube(s)
    INFO: Removing appmenus for 'disp6779' in 'dom0'
    INFO: Removing appmenus for 'disp3770' in 'dom0'
    INFO: vm.disp3770: Removing volume root: qubes_dom0/vm-disp3770-root
    INFO: vm.disp3770: Removing volume private: qubes_dom0/vm-disp3770-private
    INFO: vm.disp3770: Removing volume volatile: qubes_dom0/vm-disp3770-volatile
    INFO: vm.disp3770: Removing volume kernel: 6.18.66-2.fc41
disposables of test-dvm left: 0; preload list: ''

### R6b: two clones of pair-a that were never started, started at the same moment  [2026-12-15T14:30:04Z]
==> /tmp/test-x.out <==
qvm-start pair-a2 exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-a3 exit code: 0
pair-a2|Running|test-fw|10.137.77.55 pair-a3|Running|test-fw|10.137.77.55 

### R7: the private volume of pair-b before and after a start attempt while pair-a runs with the same IP  [2026-12-15T14:30:26Z]
$ qvm-start pair-a
qvm-start exit code: 0
$ qvm-start pair-b
qvm-start exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 
qvm-volume info pair-b:private, revisions before:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797285032-back
      1797344765-back
revisions after:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797344765-back
      1797345040-back
volume info changed

### end stock  [2026-12-15T14:30:55Z]
```

</details>

<details><summary>After: 4.3.53 rebuilt with the commit</summary>

```text
### arm patched (full)  [2026-12-15T14:31:04Z]
qubes-core-dom0-4.3.53-1.pr1011.fc41.noarch
0ba552e2f1afe8512ba1393dbbe466236aebedd0ab12e9b7d491af970414d447  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 1

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-15T14:31:08Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-15T14:31:08Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
$ qvm-start work-clone
Error: IP address already in use on test-fw
qvm-start exit code: 1
work|Running|test-fw|10.137.77.33 work-clone|Halted|test-fw|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply
qubesd journal:
    INFO: vm.work-clone: Starting qube work-clone
    ERROR: vm.work-clone: Start failed: IP address already in use on test-fw
after removing the clone and setting the rule of work again:
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R1: the clone starts once the original is halted  [2026-12-15T14:31:19Z]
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

### R5: two disposables of test-dvm at the same time (template_for_dispvms, manually set IP 10.137.77.44)  [2026-12-15T14:31:44Z]
first disposable: disp6172|Running|10.137.77.44|test-dvm 
$ qvm-run -p --no-gui --dispvm=test-dvm 'echo another disposable runs'
@dispvm:test-dvm: IP address already in use on test-fw
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 466, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 545, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 131, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp6454'
qvm-run exit code: 1
$ qvm-run -p --no-gui --dispvm=test-dvm 'echo another disposable runs'
@dispvm:test-dvm: IP address already in use on test-fw
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 466, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 545, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 131, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 96, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 883, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 130, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp3815'
qvm-run exit code: 1
disposables of test-dvm now: disp3815|Halted|10.137.77.44|test-dvm disp6172|Running|10.137.77.44|test-dvm disp6454|Halted|10.137.77.44|test-dvm 
qubesd journal:
    ERROR: vm.disp6454: Start failed: IP address already in use on test-fw
    ERROR: vm.disp3815: Start failed: IP address already in use on test-fw
disposables of test-dvm 5 s after killing the running ones: disp3815|Halted disp6454|Halted 

### R6a: two halted qubes with one manually set IP (10.137.77.55), both started before, started at the same moment  [2026-12-15T14:32:03Z]
==> /tmp/test-x.out <==
qvm-start pair-a exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-b exit code: 0
pair-a|Running|test-fw|10.137.77.55 pair-b|Running|test-fw|10.137.77.55 

### R2: a clone whose IP is reset to the automatic one runs beside the original  [2026-12-15T14:32:18Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.0.32
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-fw|10.137.0.32 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R3: the same manually set IP behind another net qube  [2026-12-15T14:32:34Z]
$ qvm-clone work work-clone
clone: ip=10.137.77.33 netvm=test-fw, rule: 0 accept - - - - - - -;
clone: ip=10.137.77.33 netvm=test-net
$ qvm-start work-clone
qvm-start exit code: 0
work|Running|test-fw|10.137.77.33 work-clone|Running|test-net|10.137.77.33 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;

### R5b: preload-dispvm-max=2 on test-dvm, watched for 100 s  [2026-12-15T14:32:49Z]
t=20s preload list: 'disp756 disp6804'; disposables of test-dvm: disp6804|Paused disp756|Paused 
t=40s preload list: 'disp756 disp6804'; disposables of test-dvm: disp6804|Paused disp756|Paused 
t=60s preload list: 'disp756 disp6804'; disposables of test-dvm: disp6804|Paused disp756|Paused 
t=80s preload list: 'disp756 disp6804'; disposables of test-dvm: disp6804|Paused disp756|Paused 
t=100s preload list: 'disp756 disp6804'; disposables of test-dvm: disp6804|Paused disp756|Paused 
qubesd journal in that time: 0 'Start failed' lines, 1 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '2'
    INFO: vm.test-dvm: Preloading '2' qube(s)
disposables of test-dvm left: 0; preload list: ''

### R5c: preload-dispvm-max=1 on test-dvm, the preloaded disposable taken into use, the refill watched for 60 s  [2026-12-15T14:34:45Z]
before use: preload list 'disp850'; disposables of test-dvm: disp850|Paused|10.137.77.44 
$ qvm-run --no-gui --dispvm=test-dvm 'sleep 50'   (in the background)
t=10s preload list: 'disp9483'; disposables of test-dvm: disp850|Running|10.137.77.44 disp9483|Halted|10.137.77.44 
t=20s preload list: 'disp9483'; disposables of test-dvm: disp850|Running|10.137.77.44 disp9483|Halted|10.137.77.44 
t=30s preload list: 'disp9483'; disposables of test-dvm: disp850|Running|10.137.77.44 disp9483|Halted|10.137.77.44 
t=40s preload list: 'disp9483'; disposables of test-dvm: disp850|Running|10.137.77.44 disp9483|Halted|10.137.77.44 
t=50s preload list: 'disp9483'; disposables of test-dvm: disp9483|Halted|10.137.77.44 
t=60s preload list: 'disp9483'; disposables of test-dvm: disp9483|Halted|10.137.77.44 
qubesd journal in that time: 1 'Start failed' lines, 2 'Preloading' lines
    INFO: vm.test-dvm: Received preload event 'start' because local feature was set to '1'
    INFO: vm.test-dvm: Preloading '1' qube(s)
    INFO: Removing appmenus for 'disp850' in 'dom0'
    INFO: vm.test-dvm: Removing qube(s) from preloaded list because qube was requested: 'disp850'
    INFO: vm.test-dvm: Received preload event 'used' for dispvm 'disp850' with a delay of 3.0 second(s)
    INFO: vm.test-dvm: Preloading '1' qube(s)
    INFO: Removing appmenus for 'disp9483' in 'dom0'
    ERROR: vm.disp9483: Start failed: IP address already in use on test-fw
    INFO: Removing appmenus for 'disp850' in 'dom0'
    INFO: vm.disp850: Removing volume root: qubes_dom0/vm-disp850-root
    INFO: vm.disp850: Removing volume private: qubes_dom0/vm-disp850-private
    INFO: vm.disp850: Removing volume volatile: qubes_dom0/vm-disp850-volatile
    INFO: vm.disp850: Removing volume kernel: 6.18.66-2.fc41
disposables of test-dvm left: 0; preload list: ''

### R6b: two clones of pair-a that were never started, started at the same moment  [2026-12-15T14:36:14Z]
==> /tmp/test-x.out <==
qvm-start pair-a2 exit code: 0
==> /tmp/test-y.out <==
qvm-start pair-a3 exit code: 0
pair-a2|Running|test-fw|10.137.77.55 pair-a3|Running|test-fw|10.137.77.55 

### R7: the private volume of pair-b before and after a start attempt while pair-a runs with the same IP  [2026-12-15T14:36:36Z]
$ qvm-start pair-a
qvm-start exit code: 0
$ qvm-start pair-b
Error: IP address already in use on test-fw
qvm-start exit code: 1
pair-a|Running|test-fw|10.137.77.55 pair-b|Halted|test-fw|10.137.77.55 
qvm-volume info pair-b:private, revisions before:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797345040-back
      1797345134-back
revisions after:
    revisions_to_keep  2
    ephemeral          False
    List of available revisions (for revert):
      1797345040-back
      1797345134-back
volume info unchanged

### end patched  [2026-12-15T14:36:56Z]
```

</details>

<details><summary>After the revert: signed qubes-core-dom0 4.3.53 again</summary>

```text
### arm reverted (core)  [2026-12-15T14:37:06Z]
qubes-core-dom0-4.3.53-1.fc41.noarch
9ab6c00948a2b180744fc4ab1ffae5fad526e03e3db43537d11aaec3168374e5  /usr/lib/python3.13/site-packages/qubes/vm/mix/net.py
lines with on_domain_pre_start_net in the installed net.py: 0

### 1: work runs behind test-fw with the manually set IP 10.137.77.33 and one firewall rule, drop  [2026-12-15T14:37:09Z]
work|Running|test-fw|10.137.77.33 test-fw|Running|test-net|10.137.0.19 test-net|Running|-|10.137.0.16 
QubesDB in test-fw: /qubes-firewall/10.137.77.33/0000 = action=drop
nftables in test-fw, rules for 10.137.77.33:  reject with icmp admin-prohibited; reject with icmp admin-prohibited;
dom0, qvm-firewall work list: 0 drop - - - - - - -;
from work: ping 10.137.0.16: no reply

### 2: clone work while it runs, give the clone an accept rule, start the clone  [2026-12-15T14:37:09Z]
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

### end reverted  [2026-12-15T14:37:33Z]
```

</details>

<details><summary>Unit test on main: with the commit, without it, and with single conditions removed</summary>

```text
commit under test: ac9afc583c9d0ae9637887c1c3939777b2c6447f (tree 6ac8737048fed14eda851b9e87b47ac9f9fced37) on a9419362d5b9acfb72f855c8037f8d7323180505 a9419362
--- arm 2, fix: the branch
    14 passed, 1 skipped, 1 warning in 0.56s
--- arm 1, base: the tests of the branch on a9419362d5b9acfb72f855c8037f8d7323180505's qubes/vm/mix/net.py
    >       with self.assertRaises(qubes.exc.QubesVMError):
    E       AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.69s
--- arm 3, reverted: git revert of the commit, tests kept
    >       with self.assertRaises(qubes.exc.QubesVMError):
    E       AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.65s
--- mutation: the qube being started is not skipped
    >       vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: IP address already in use on test-inst-netvm1
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.76s
--- mutation: an unset IPv6 address is not ignored
    >       vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: IP address already in use on test-inst-netvm1
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.85s
--- mutation: IPv4 only
    >       with self.assertRaises(qubes.exc.QubesVMError):
    E       AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.67s
--- mutation: IPv6 only
    >       with self.assertRaises(qubes.exc.QubesVMError):
    E       AssertionError: QubesVMError not raised
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.61s
--- mutation: halted qubes refused too
    >       vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: IP address already in use on test-inst-netvm1
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.65s
--- mutation: a qube without a netvm is not skipped
    >       self.netvm1.fire_event("domain-pre-start", pre_event=True)
    >       for vm in self.netvm.connected_vms:
    E       AttributeError: 'NoneType' object has no attribute 'connected_vms'
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.71s
--- mutation: qubes behind other netvms count too
    >       vm.fire_event("domain-pre-start", pre_event=True)
    >               raise qubes.exc.QubesVMError(
    E               qubes.exc.QubesVMError: IP address already in use on test-inst-netvm1
    FAILED qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_190_start_with_ip_in_use
    1 failed, 13 passed, 1 skipped, 1 warning in 0.55s
--- the branch again, unchanged
    14 passed, 1 skipped, 1 warning in 0.63s
```

</details>

<details><summary>CI's test and lint commands on main and on the branch</summary>

```text
# CI's commands, run on main (a9419362) and on the revised branch of QubesOS/qubes-core-admin#1011 (ac9afc58)
# Container test-fc41: Fedora 41, Python 3.13.9, pytest 8.3.4, black 26.12.0, pylint 4.2.0, mypy 1.16.0.
# main: 14 Dec 2026, 21:51 to 22:01 UTC (scratch run 4). Branch ac9afc58, tree 6ac8737048fed14eda851b9e87b47ac9f9fced37:
# 15 Dec 2026, 11:44 to 11:49 UTC (scratch run 5). Both runs use the same container and the same commands.
# Commands, from .gitlab-ci.yml and the repository guide:
#   PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests            (checks:tests)
#   black -l80 --check --diff --extend-exclude artifacts/ qubes         (lint)
#   PYTHONPATH=test-packages:<qubes-core-qrexec> python3 -m pylint qubes (checks:pylint)
#   mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes (mypy)
# The 50 tests that fail or error on main are storage tests the container cannot run (reflink pools on Btrfs,
# XFS and ext4, file volumes, initial pools). The same 50 fail on the branch (comm of the two sorted lists is
# empty both ways). The branch has one test more (test_190_start_with_ip_in_use), and it passes.

## ./run-tests
===== main (a9419362) 2026-12-14T21:51:02Z
exit=1 14 failed, 1072 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 264.48s (0:04:24)
failed or errored: 50
===== pr1011 (ac9afc58) 2026-12-15T11:44:11Z
exit=1 14 failed, 1073 passed, 126 skipped, 3 xfailed, 1 warning, 36 errors in 264.83s (0:04:24)
failed or errored: 50
===== only on pr1011 (not on main):
===== only on main (not on pr1011):

## black, pylint, mypy
===== main (a9419362) 2026-12-14T22:00:13Z
black exit=0 134 files would be left unchanged.
pylint exit=0 Your code has been rated at 10.00/10 messages: 0
mypy exit=0: qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked ... / Success: no issues found in 63 source files
===== pr1011 (ac9afc58) 2026-12-15T11:48:37Z
black exit=0 134 files would be left unchanged.
pylint exit=0 Your code has been rated at 10.00/10 messages: 0
mypy exit=0: Success: no issues found in 63 source files / qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked ... (the same two lines as on main, printed in the other order)
```

</details>
