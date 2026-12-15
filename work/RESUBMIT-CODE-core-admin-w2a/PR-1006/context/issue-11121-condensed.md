# qmemman constantly tries to give memory to preloaded disposables #11121 [open] by marmarek at 2026-09-09T23:31:32Z
labels: C: core, P: default, needs diagnosis, affects-4.3
assignees: 

### Qubes OS release

Qubes OS 4.3

### Brief summary

If there is enough free memory, qmemman constantly tries to give some to preloaded disposables (which are paused and won't use it).

### Steps to reproduce

1. Have system with some free memory for example very few qubes running
2. Ensure there are some preloaded disposables
3.


### Expected behavior

Qmemman ignores preloaded disposables (or maybe more generally paused VMs)

### Actual behavior

It constantly tries to re-allocate memory, causing significant load in VMs (process xen-balloon takes 20-40% CPU). After enabling debugging in qmemman I got a ton of entries like this:
```
Sep 09 19:16:20 dom0 qmemman.daemon.algo[32983]: mem_info(xen_free_mem=9661916, dom_dict={'0': {'mem_current': 4278190080, 'mem_actual': 4294967296, 'mem_max': 4294967296, 'mem_used': 1500839936, 'domid': '0', 'last_target': 4294967296, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '1': {'mem_current': 297840640, 'mem_actual': 297840640, 'mem_max': 314572800, 'mem_used': None, 'domid': '1', 'last_target': 297795584, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '2': {'mem_current': 150994944, 'mem_actual': 150994944, 'mem_max': 150994944, 'mem_used': None, 'domid': '2', 'last_target': 150994944, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '3': {'mem_current': 402698240, 'mem_actual': 402698240, 'mem_max': 419430400, 'mem_used': None, 'domid': '3', 'last_target': 402653184, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '4': {'mem_current': 150994944, 'mem_actual': 150994944, 'mem_max': 150994944, 'mem_used': None, 'domid': '4', 'last_target': 150994944, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '5': {'mem_current': 2565304320, 'mem_actual': 2582024376, 'mem_max': 4194304000, 'mem_used': 392294400, 'domid': '5', 'last_target': 2582024376, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '6': {'mem_current': 3663962112, 'mem_actual': 3680682584, 'mem_max': 4194304000, 'mem_used': 596733952, 'domid': '6', 'last_target': 3680682584, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '7': {'mem_current': 404566016, 'mem_actual': 1982023863, 'mem_max': 4194304000, 'mem_used': 280645632, 'domid': '7', 'last_target': 1982023863, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '8': {'mem_current': 369127424, 'mem_actual': 1992347446, 'mem_max': 4194304000, 'mem_used': 282566656, 'domid': '8', 'last_target': 1992347446, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '11': {'mem_current': 2979725312, 'mem_actual': 2979725312, 'mem_max': 4194304000, 'mem_used': 459788288, 'domid': '11', 'last_target': 2944736548, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '12': {'mem_current': 3227222016, 'mem_actual': 3243944373, 'mem_max': 4194304000, 'mem_used': 591835136, 'domid': '12', 'last_target': 3243944373, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '13': {'mem_current': 2995171328, 'mem_actual': 3011894871, 'mem_max': 4194304000, 'mem_used': 472285184, 'domid': '13', 'last_target': 3011894871, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '16': {'mem_current': 2563575808, 'mem_actual': 2612422814, 'mem_max': 4194304000, 'mem_used': 397950976, 'domid': '16', 'last_target': 2612422814, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '17': {'mem_current': 2028478464, 'mem_actual': 2070379650, 'mem_max': 4194304000, 'mem_used': 297086976, 'domid': '17', 'last_target': 2070379650, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '22': {'mem_current': 378396672, 'mem_actual': 1901020052, 'mem_max': 4194304000, 'mem_used': 265572352, 'domid': '22', 'last_target': 1901020052, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, '23': {'mem_current': 419487744, 'mem_actual': 1703705335, 'mem_max': 4194304000, 'mem_used': 228855808, 'domid': '23', 'last_target': 1703705335, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}})
Sep 09 19:16:20 dom0 qmemman.daemon.algo[32983]: balance_when_enough_mem(xen_free_mem=9661916, total_mem_pref=7846391878, total_available_mem=24218408010)
Sep 09 19:16:20 dom0 qmemman.daemon.algo[32983]: mem_left=5099193600 acceptors_count=11
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: is_balance_req_significant(memset_reqs=[('5', 2545093562), ('6', 3630099960), ('7', 1952548590), ('8', 1962743893), ('11', 2903298711), ('13', 2969622532), ('16', 2575114272), ('17', 2039806477), ('22', 1872551324), ('23', 1677688418), ('0', 4294967296), ('12', 3604100848)], xenfree=62090716)
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: is_balance_req_significant return True
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: stat: dom '0' act=4294967296 pref=2301091916 last_target=4294967296
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: stat: dom '5' act=2582024376 pref=509982720 last_target=2582024376
... [21 lines cut] ...
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: mem-set domain 0 to 4294967296
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: do_balance dom='12' sleeping ntries=5
Sep 09 19:16:20 dom0 qmemman.systemstate[32983]: mem-set domain 12 to 3604100848
```

xid 7, 8, 22 and 23 are preloaded

### Additional information

Disabling preloading "fixes" high CPU usage, but it isn't really desirable solution...

## ben-grande (NONE) at 2026-09-10T14:35:18Z

> It constantly tries to re-allocate memory, causing significant load in VMs (process xen-balloon takes 20-40% CPU)

I could not reproduce the constant reallocation even having a lot of free memory, nor the high CPU load for the kernel thread, but I did manage to exclude paused domains from redistributing memory.

## marmarek (MEMBER) at 2026-11-04T03:39:13Z

Unfortunately, this still happens, with qubes-core-dom0 4.3.53

Here is some log when it happens (unfiltered, quite big): 

[qmemman2.log](https://github.com/user-attachments/files/34350341/qmemman2.log)

## ben-grande (NONE) at 2026-11-05T15:46:30Z

The log from above was recoded in a timespan of 1m30s.

<details><summary>Filtered meminfo changes of a single qube</summary>
<p>

```
2026-11-04 00:29:51,765 qmemman.daemon.xswatcher[2363444]: watch_loop result=('/local/domain/9255/memory/meminfo', WatchType(func=<function XSWatcher.meminfo_changed at 0x7248528584a0>, param='9255'))
2026-11-04 00:29:51,766 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'306136')
2026-11-04 00:29:51,771 qmemman.systemstate[2363444]: stat: dom '9255' act=2789036032 pref=407528243 last_target=2788980736
2026-11-04 00:29:51,878 qmemman.systemstate[2363444]: mem-set domain 9255 to 3091142253
2026-11-04 00:29:51,883 qmemman.systemstate[2363444]: stat: dom '9255' act=3091142253 pref=407528243 last_target=3091142253
2026-11-04 00:29:52,090 qmemman.systemstate[2363444]: mem-set domain 9255 to 3140259764
2026-11-04 00:29:52,101 qmemman.daemon.xswatcher[2363444]: watch_loop result=('/local/domain/9255/memory/meminfo', WatchType(func=<function XSWatcher.meminfo_changed at 0x7248528584a0>, param='9255'))
... [1014 lines cut] ...
2026-11-04 00:31:18,913 qmemman.systemstate[2363444]: stat: dom '9255' act=3309843818 pref=661260288 last_target=3309843818
2026-11-04 00:31:19,019 qmemman.systemstate[2363444]: mem-set domain 9255 to 3629230792
2026-11-04 00:31:19,024 qmemman.systemstate[2363444]: stat: dom '9255' act=3629230792 pref=661260288 last_target=3629230792
```

</p>
</details> 

<details><summary>Just the meminfo reports</summary>
<p>

```
2026-11-04 00:29:51,766 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'306136')
2026-11-04 00:29:52,101 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'342140')
2026-11-04 00:29:52,554 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'308780')
2026-11-04 00:29:57,520 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'422696')
2026-11-04 00:29:58,322 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'389676')
2026-11-04 00:29:58,428 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'305316')
2026-11-04 00:29:59,603 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'437712')
... [141 lines cut] ...
2026-11-04 00:31:18,573 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'434664')
2026-11-04 00:31:18,686 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'402532')
2026-11-04 00:31:18,910 qmemman.systemstate[2363444]: refresh_meminfo(domid=9255, untrusted_meminfo_key=b'496740')
```

</p>
</details> 

<details><summary>Filtering mem-set and meminfo reports of a single domain, the small number is meminfo in KiB and the larger number is mem-set in bytes</summary>
<p>

```
306136
3091142253
3140259764
342140
3270475158
3229557216
3277519866
... [501 lines cut] ...
3309843818
496740
3629230792
```

</p>
</details> 

<details><summary>And if I convert the data above to KiB</summary>
<p>

```python3
numbers = """306136
3091142253
3140259764
342140
3270475158
3229557216
3277519866
... [269 lines cut] ...
        print(f"meminfo {value}")
    else:
        print(f"mem-set {value / 1024:.0f}")
```

```
meminfo 306136
mem-set 3018694
mem-set 3066660
meminfo 342140
mem-set 3193823
mem-set 3153864
mem-set 3200703
... [262 lines cut] ...
meminfo 428260
mem-set 3391353
mem-set 3511255
```

</p>
</details> 

It seems very strange that it constantly keeps issuing `mem-set` for domain that is not needing it.

---

> * Have system with some free memory for example very few qubes running

<details><summary>There also doesn't seem to be much memory that is not allocated</summary>
<p>

```
xen_free_mem  635032336
xen_free_mem  635032336
xen_free_mem  635032336
xenfree       687461136
xenfree       687461136
xen_free_mem  635032336
xen_free_mem  635032336
... [3442 lines cut] ...
xen_free_mem  28923633
xenfree       81352433
xenfree       81352433
```

</p>
</details> 

On the other hand, dom0 remains with `mem_actual=4294967296` (4096MiB), so it hasn't reduced, so if dom0 is not giving memory to other qubes, they aren't requesting a lot of memory.

---

I tested with `qubes-core-dom0-4.4.1-1.68.fc41.noarch`, all qubes with Fedora 44, `qubes-utils-4.3.19-1-17.fc44`. I preload 3 disposables, plus starting work, personal, sys-firewall and sys-net. I tested with 32G available, then with 8G available. I did only get bursts of actions on qmemman when opening or closing an application. I did not get an endless stream of actions for 90s like you did, so I am unable to reproduce the issue.

Is the new report happening on the same machine as before? Is it a testing machine that I could have access to? Else, can you make the same setup on some HAL? Should I attempt to reproduce on R4.3 as in your first post instead of R4.4? With which template and is testing enabled in them?

## marmarek (MEMBER) at 2026-11-05T16:03:43Z

This one I cannot give you access to. Maybe it is something on R4.3 specifically? It's a fully up to date system. I think the only special thing there is a bit higher preloaded count (3 instead of 2). I tried also restarting qmemman daemon (just in case it's some weird internal state), but it didn't help. All the qubes are idle (some with terminal window open, that's all) at the time it happens.

## ben-grande (NONE) at 2026-11-06T10:33:59Z

Could I please have a HAL on R4.3, or be given steps so that I could do it? I checked what is available to me and all are in R4.4.

## marmarek (MEMBER) at 2026-11-06T10:52:38Z

Should be done soon on test-15: https://github.com/QubesOS/qubes-linux-kernel/pull/662#issuecomment-6683108864

## marmarek (MEMBER) at 2026-11-06T10:54:32Z

BTW, I think I got similar effect without any preloaded dispvm, but there I'm not 100% sure if it wasn't really one VM requesting up/down memory a lot (it was doing something, not idle)

## ben-grande (NONE) at 2026-11-06T11:04:22Z

[![openQA build status](https://openqa.qubes-os.org/tests/overview/badge?distri=qubesos&version=4.3&build=202611061050-4.3&groupid=12)](https://openqa.qubes-os.org/tests/overview?distri=qubesos&version=4.3&build=202611061050-4.3&groupid=12)

## ben-grande (NONE) at 2026-11-06T14:56:41Z

Documented the flashing command: https://github.com/QubesOS/qubes-doc/pull/1769.

I am testing the on hal15, R4.3, kernel 7.2.9-1, checking `xen-balloon` kernel thread and other process for CPU and memory consumption on dom0 and `updatevm`. I have tested with `sys-whonix` and `sys-firewall` as `updatevm`. I have also tested updating dom0 and all templates in the system. I also did try to conduct other tests, just related to using qubes-dom0-update, and also opening and closing applications in qubes. I did not face the issue. 

I grepped for the amount of meminfo requests made by your system in 90s, it was ~700, almost the same amount the hal15 did in 1h. I will let the journal be recorded to a file over the weekend, and will see what happens on Monday.

If the issue is unrelated to paused qubes, it might be something for https://github.com/QubesOS/qubes-issues/issues/9227.

## marmarek (MEMBER) at 2026-11-06T15:22:43Z

> I am testing the on hal15

It's hal9015 (newer model of https://en.wikipedia.org/wiki/HAL_9000 ;) ). And technically HAL is the thing controlling test laptop (test-15), not the test laptop itself.

## ben-grande (NONE) at 2026-11-09T08:39:53Z

Monday, 3 days later, test-15 didn't report unstoppable bursts, the requests didn't increase by much, ~100. So it needs to be a system with some kind of interaction at least. I did suspend the system and woke it up, and will see what happens in the next hours.

## ben-grande (NONE) at 2026-11-10T14:12:28Z

Tuesday, 4 days later, still nothing. I can release the hw when you'd like, or I can wait some days and check from time to time.

## marmarek (MEMBER) at 2026-11-10T14:35:14Z

I don't think waiting is going to reproduce it. There must be some specific action that triggers the issue, we just don't know what that is. Maybe restarting some qube several times, or using a lot of disposables? As you can see by the domid values in the logs, there was quite a few VM startups. Or maybe some specific pattern of memory reported by VMs? Like, specifically high or low values

## ben-grande (NONE) at 2026-11-10T15:19:07Z

The test-15 has 48G of memory and seems to be handling 15 preloaded disposables well, with still 18G of free memory. Will be requesting 10.000 disposables and will see how the system behaves after that. 

## ben-grande (NONE) at 2026-11-11T09:05:51Z

When the libvirt ID reached a bit over 3.000, GUI crashed, couldn't login graphically, but could SSH.

<details><summary>virsh list</summary>
<p>

```
user@dom0:~$ sudo virsh list
 Id     Name           State
--------------------------------
 0      Domain-0       running
 17     sys-net        running
 19     sys-firewall   running
 20     sys-whonix     running
... [18 lines cut] ...
 3278   disp6524       paused
 3279   disp2128       paused
 3280   disp9311       paused
```

</p>
</details> 


There were 1.000 `qubes.WaitForSession` hanging, consuming a lot of all CPU cores. Reminder to backport:

- https://github.com/QubesOS/qubes-issues/issues/10443

I did then set `wait-for-session=0` in `/etc/qubes/rpc-config/qubes.Notifications`. Killed the `qubes.WaitForSession`, the CPU consumption dropped a lot, but still couldn't login to the graphical session.

<details><summary>Broken grapical session</summary>
<p>

```
Nov 11 08:49:43 dom0 systemd[3898]: Started gnome-keyring-daemon.service - GNOME Keyring daemon.
Nov 11 08:49:43 dom0 gnome-keyring-daemon[1507434]: GNOME_KEYRING_CONTROL=/run/user/1000/keyring
Nov 11 08:49:43 dom0 gnome-keyring-daemon[1507434]: daemon/gkd-main.c:933 Couldn't get object path: GDBus.Error:org.freedesktop.login1.NoSuchSession: No session '25' known
Nov 11 08:49:43 dom0 gnome-keyring-d[1507434]: daemon/gkd-main.c:933 Couldn't get object path: GDBus.Error:org.freedesktop.login1.NoSuchSession: No session '25' known
Nov 11 08:49:43 dom0 wireplumber[3913]: spa.bluez5: BlueZ system service is not available
Nov 11 08:49:44 dom0 systemd[3898]: Started dbus-:1.13-org.a11y.atspi.Registry@8.service.
Nov 11 08:49:44 dom0 at-spi2-registryd[1507505]: SpiRegistry daemon is running with well-known name - org.a11y.atspi.Registry
... [150 lines cut] ...
Nov 11 08:49:47 dom0 widget-wrapper[1507876]: Authorization required, but no authorization protocol specified
Nov 11 08:49:47 dom0 widget-wrapper[1507876]: xhost:  unable to open display ":0"
Nov 11 08:49:47 dom0 widget-wrapper[1507587]: exiting with 0
```

</p>
</details> 

Looking at the failed units, it is not clear what should be restarted:

<details><summary>Failed units</summary>
<p>

```
user@dom0:~$ systemctl --user --failed
  UNIT                   LOAD   ACTIVE SUB    DESCRIPTION
● qubes-app-menu.service loaded failed failed Qubes Application Menu
● xfce4-notifyd.service  loaded failed failed XFCE notifications service

Legend: LOAD   → Reflects whether the unit definition was properly loaded.
        ACTIVE → The high-level unit activation state, i.e. generalization of SUB.
... [4 lines cut] ...
  UNIT LOAD ACTIVE SUB DESCRIPTION

0 loaded units listed.
```

</p>
</details> 

I have seen other issues where people restart some parts of the window manager, but I'd prefer to restart the system, to have a somewhat more stable one. Will then rerun the tests till 10.000 domains.

## ben-grande (NONE) at 2026-11-11T16:36:49Z

Over 4.000 domains created, system still is normal.

```sh
f(){
  date
  i=0
  while test $i -lt 10000; do
    qvm-run --no-gui -p --service --dispvm -- qubes.WaitForRunningSystem
    i=$((i+1))
  done
  date
}
time f 
```
If this doesn't cause the issue, I will make it open xterm and close it everytime, so there is some spike in memory request.

## ben-grande (NONE) at 2026-11-16T12:41:22Z

It did reach `10010` libvirt IDs. I should have configured `qubes.config.max_dispid` to a higher value. qmemman logged 4 million lines, 1.8G when uncompressed.
 
[qmemman.tar.xz.gz](https://github.com/user-attachments/files/34914455/qmemman.tar.xz.gz)

The archive if `.xz`, but github only accepts archives with `.gz` suffix, so I just added the suffix to the filename, but it really is `.xz`.

## ben-grande (NONE) at 2026-11-23T10:40:27Z

I ended up generating 16.000 domains, without preloading, with preloading 3-4 and with preloading 10-15. The only issue I encountered was qubes-app-menu not freeing memory, but this is out of scope of this issue.

## ben-grande (NONE) at 2026-11-24T14:58:58Z

@piotrbartman did you solve this?

## piotrbartman (MEMBER) at 2026-11-24T15:14:51Z

Nope, sorry for the noise, GitHub closed it when I synced main of my fork, which brought in your d9fb667 with Fixes: …/11121. Reopening. Maybe we should avoid putting "Fixes" in commit messages... 

## marmarek (MEMBER) at 2026-11-24T15:24:10Z

> Maybe we should avoid putting "Fixes" in commit messages...

While I understand sometimes false positives, I still prefer to have them, as it make it much easier to track context for commits, especially when doing backports.
It would be nice to limit auto-closing to pushes to @QubesOS org, not forks, but I don't think github supports such option...

## piotrbartman (MEMBER) at 2026-11-24T15:36:42Z

fair

## faycalbaklouti (NONE) at 2026-12-09T09:07:16Z

I analyzed `qmemman2.log` (the 82 s after `qmemmand`'s initial 5.8 s startup, 661 meminfo events) against current `main`:

- Preloaded disposables are not the target: The three paused disposables (`9287`, `9288`, `9289`) are skipped in all 661 balance passes (`paused no_progress`) and receive zero target changes. All 1,494 target changes go to six running qubes.
- What drives the loop: Four running qubes (`9245`, `9249`, `9255`, `9256`) each report a new used-memory value about once per second (median swing 66–79 MiB). Because `balance_when_enough_mem()` sets every target to `0.999 * pref * T / P` (`T/P = 3.4` here), each ~75 MiB report moves ~495 MiB of targets: 354 balances in 82 s (4.3/s), 182 GiB of total target changes, and `GLOBAL_LOCK` held ~78% of the time in `0.1 s` wait-loop sleeps.
- Effect of rate-limiting: Replaying the recorded values through `qmemman` with a simulated 1 GiB/s balloon drops rebalances from 337 to 17 with PR https://github.com/QubesOS/qubes-core-admin/pull/1006 (surplus-only balances at most once per 5 s). Larger steps hit the 0.5 s donor-wait timeout more often: 6 of 17 vs 0 of 337 on `main` (5 of 354 in the real log).

Caveat: this explains why small swings trigger constant system-wide ballooning, not why those four idle qubes report ~70 MiB swings every second (balloon feedback is possible but unproven). Not tested on bare metal yet.

To A/B test on `qubes-core-dom0` 4.3.53 as `root` in `dom0` (requires `patch` via `qubes-dom0-update patch`):

```sh
mkdir -p /tmp/qmemman-ab
cp -a /usr/lib/python3.*/site-packages/qubes /tmp/qmemman-ab/
patch -d /tmp/qmemman-ab -p1 < 1006.patch   # download from PR URL + .patch
systemctl stop qubes-qmemman
PYTHONPATH=/tmp/qmemman-ab python3 /usr/bin/qmemmand -f
# Ctrl-C, then restore with: systemctl start qubes-qmemman
```

Compare `memory/target` write rate and `xen-balloon` CPU across stock -> patched -> stock.

Written with AI assistance.

