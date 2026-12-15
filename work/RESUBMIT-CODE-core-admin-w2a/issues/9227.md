# `xen-balloon` consumes 15-30%+ CPU on idle in user qubes #9227 [open] by jamke at 2024-05-14T05:42:31Z
labels: C: Xen, P: default, needs diagnosis, affects-4.1, affects-4.2, affects-4.3

### Qubes OS release
R4.1
Used template is based on `fedora-38-minimal`.
Both OS and template are up to date.

### Brief summary
`xen-balloon` command consumes 30%+ CPU on idle.
Happens with several qubes more often that others based on the same template.

### Steps to reproduce
Use qube A while qube B shows no applications and should idle and do nothing.

### Expected behavior
Qube B consumes 0% CPU

### Actual behavior
Qube B consumes 15-35% CPU constantly or from time to time. 
`top` shows that `xen-balloon` command is the only one that consumes this.

### Additional
* This problem of `xen-balloon` consuming CPU already happened in past but for dom0 (in 2021-2022):
https://forum.qubes-os.org/t/high-dom0-cpu-usage-by-xen-balloon/6732/
But I have everything up to date for R4.1, so it is expected to be fixed long time ago. i also have it in AppVMs, not `dom0`. Probably related, though.

* It's probably a regression of the last year or so, before that I have never had this situation before, even with the same  template.



### [issue_comments] UndeadDevel (NONE) at 2024-05-14T08:31:05Z

I've seen this symptom (~15-20% CPU usage in idle qubes) as well quite often (not sure about 4.1, but definitely in 4.2), but every time I launch a terminal in them and execute `top`, the CPU usage drops to very low (normal) levels again...did you use an admin console from a management disp VM to "catch" the `xen-balloon` process? The one thing that sometimes flashed for a moment with high-ish CPU usage in `top` was the `Xorg` process, but that may just be related to the fact that I just launched a terminal in that qube.

Edit: I've now been able to confirm that it's not `xen-balloon`, but `Xorg` and `at-spi2` who are the culprits.

### [issue_comments] jamke (NONE) at 2024-05-15T05:10:42Z

@UndeadDevel I use terminal (`konsole`), and `top`. Nothing fancy in my case. `xen-balloon` is shown as the top consumer. Can go to 0% in a few seconds, or can stay 15-35% for a longer time, for like minutes.

### [issue_comments] neowutran (NONE) at 2024-05-30T18:13:16Z

I had the same issue some months  ago. 
Multiple VM with memory balancing enabled, max memory of all those VM combined exceeded the machine physical RAM. 
And it feel like they were competing to grab as much ram as possible while not actually needing it. 

I ended up disabling memory balancing for VMs that don't have a lot of RAM consumption variation

### [issue_comments] marmarek (MEMBER) at 2024-05-31T11:22:06Z

> And it feel like they were competing to grab as much ram as possible while not actually needing it.

This is by design - qmemman assign as much memory as possible (up to maxmem). Linux will use excess memory for disk cache, which does help with performance.

### [issue_comments] jamke (NONE) at 2024-06-01T06:07:49Z

@marmarek what is `xen-balloon` used for? 
Search does not show much for me, it's not even in `where` results.

### [issue_comments] marmarek (MEMBER) at 2024-06-01T07:17:26Z

xen-balloon is a kernel thread responsible for dynamically resizing VM memory

### [issue_comments] vzvva (NONE) at 2025-03-12T08:02:36Z

I have a similar issue with sys-usb. I recreated sys-usb, but after one month, the symptom returned. `Xorg` and `at-spi2` have high CPU usage, and after running a terminal in sys-usb, I see the following in the terminal [1]. For more information, please refer to the screenshots

[1]   `z [user@sys-usb ~]$ z`



![Image](https://github.com/user-attachments/assets/5fd66a11-27d3-452f-9480-1ec6943d8041)
![Image](https://github.com/user-attachments/assets/fc1d534a-7817-454a-8e51-14d696a9cd8f)



### [issue_comments] jamke (NONE) at 2025-03-15T12:52:50Z

In the topic there are 2 complains about `Xorg` and `at-spi2` processes consuming CPU. 
It's a different issue, the new ticket should be created by @UndeadDevel, @vzvva or somebody else how has it.

### [issue_comments] zvva (NONE) at 2025-03-15T12:53:19Z

您好，邮件已收到！谢谢！

### [issue_comments] vzvva (NONE) at 2025-03-15T15:52:30Z

My issue appeared again, and I recreated sys-usb with a Debian 12 template. Nothing has happened in the last two days. If it appears again, I will create a new issue. Thanks @jamke .

### [issue_comments] exquo (NONE) at 2025-04-26T07:25:29Z

I've been having this issue too: restarting after a hard power-off (while the system was stuck attempting to shut down for too long), the `xen-balloon` processes in several VMs start to consume CPU when memory would be redistributed, e.g. after starting or stopping a VM, or starting memory-intensive programs in a VM.

Here might be a hint to the cause of the problem: checking the memory settings for the VMs:

	dom0$ sudo virsh dominfo some-running-vm | grep memory
		Max memory:    409600 KiB
		Used memory:   1653817 KiB

The max memory (400MiB) is apparently *less* than the used memory (1.6GiB). This could plausibly lead to the system fighting for memory it can't have. 

To confirm that it's not the normal state of things, running the same command on another Qubes install (an older v4.0) produces

	dom0-old$ sudo virsh dominfo some-running-vm | grep memory
		Max memory:    4096000 KiB
		Used memory:   1857391 KiB

i.e. the expected max memory of 4GB for a default-settings VM included in memory balancing:

	dom0$ qvm-prefs some-vm | grep mem
		maxmem         D  4000
		memory         D  400
		stubdom_mem    U

I have tried to manually increase a VM's max memory on the affected system:

	dom0$ qvm-shutdown some-vm 
	dom0$ sudo virsh setmaxmem some-vm 4096000
	dom0$ sudo virsh dominfo some-vm | grep memory
		Max memory:    4096000 KiB
		Used memory:   409600 KiB

Seems to work, but starting the VM

	dom0$ qvm-start some-vm 
	dom0$ sudo virsh dominfo some-vm | grep memory
		Max memory:    409600 KiB
		Used memory:   3265913 KiB

resets the max memory to 400MiB, while somehow allowing the used memory to exceed it..

<details>

<summary>Logs in dom0 don't seem to contain anything special.</summary>

There are multiple entries of the type

	dom0 qmemman.systemstate[1949]: Xen free = 731993213 too small for satisfy assignments! assigned_but_unused=707520206, domdict={'0': {'memory_current': 3014443008, 'memory_actual': 3138625773, 'memory_maximum': 4294967296, 'mem_used': 1314582528, 'id': '0', 'last_target': 3138625773, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '3': {'memory_current': 719138816, 'memory_actual': 770538610, 'memory_maximum': 4194304000, 'mem_used': 388829184, 'id': '3', 'last_target': 770538610, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, …

	dom0 qmemman.systemstate[1949]: dom '10' still hold more memory than have assigned (1147658240 > 1123128266)

	dom0 qmemman.systemstate[1949]: dom '10' didnt react to memory request (holds 1147658240, requested balloon down to 1128143515)

But they are present both before and after the emergency shutdown. (And might be related to some VMs that I have suspended with `virsh -c xen dompmsuspend "$VM" mem`).

</details>




### [issue_comments] zvva (NONE) at 2025-04-26T07:25:58Z

您好，邮件已收到！谢谢！

### [issue_comments] jamke (NONE) at 2025-10-29T03:13:18Z

Currently I do not experience this issue with `xen-ballon`  on R4.2.

### [issue_comments] zvva (NONE) at 2025-10-29T03:13:53Z

您好，邮件已收到！谢谢！

### [issue_comments] jamke (NONE) at 2026-04-09T03:37:11Z

NOTE: I do not have this issue for a while. Like for a year or more.

### [issue_comments] zvva (NONE) at 2026-04-09T03:37:44Z

您好，邮件已收到！谢谢！

### [issue_comments] github-actions[bot] (NONE) at 2026-06-21T23:53:34Z

The labels on this issue currently indicate that it affects only Qubes OS 4.2 or earlier. Since [Qubes OS 4.2 has reached end of life (EOL)](https://www.qubes-os.org/news/2026/06/21/qubes-os-4-2-has-reached-end-of-life/), this issue may eventually be closed. If anyone believes that this issue should remain open, please leave a comment saying so. For example, if an issue still affects Qubes OS 4.3, then the comment "Affects 4.3" will suffice.

### [issue_comments] zvva (NONE) at 2026-06-21T23:54:05Z

您好，邮件已收到！谢谢！

### [issue_comments] RandyTheOtter (NONE) at 2026-06-25T18:09:05Z

Affects 4.3

### [issue_comments] vof0687 (NONE) at 2026-08-26T10:17:37Z



> Logs in dom0 don't seem to contain anything special.
> There are multiple entries of the type
> 
> ```
> dom0 qmemman.systemstate[1949]: Xen free = 731993213 too small for satisfy assignments! assigned_but_unused=707520206, domdict={'0': {'memory_current': 3014443008, 'memory_actual': 3138625773, 'memory_maximum': 4294967296, 'mem_used': 1314582528, 'id': '0', 'last_target': 3138625773, 'use_hotplug': False, 'no_progress': False, 'slow_memset_react': False}, '3': {'memory_current': 719138816, 'memory_actual': 770538610, 'memory_maximum': 4194304000, 'mem_used': 388829184, 'id': '3', 'last_target': 770538610, 'use_hotplug': True, 'no_progress': False, 'slow_memset_react': False}, …
> 
> dom0 qmemman.systemstate[1949]: dom '10' still hold more memory than have assigned (1147658240 > 1123128266)
> 
> dom0 qmemman.systemstate[1949]: dom '10' didnt react to memory request (holds 1147658240, requested balloon down to 1128143515)
> ```
> 
> But they are present both before and after the emergency shutdown. (And might be related to some VMs that I have suspended with `virsh -c xen dompmsuspend "$VM" mem`).

I am seeing the same logs on my device, running R4.3.1. I don't know what is causing it (I'm not doing anything unusual, definitely never called `virsh`), or what it means. Should I open a new issue? Is it definitely unrelated to this one?

### [issue_comments] zvva (NONE) at 2026-08-26T10:18:08Z

您好，邮件已收到！谢谢！

### [issue_comments] ben-grande (NONE) at 2026-11-06T15:12:40Z

> Here might be a hint to the cause of the problem: checking the memory settings for the VMs:
> 
> ```
> dom0$ sudo virsh dominfo some-running-vm | grep memory
> 	Max memory:    409600 KiB
> 	Used memory:   1653817 KiB
> ```
> 
> The max memory (400MiB) is apparently _less_ than the used memory (1.6GiB). This could plausibly lead to the system fighting for memory it can't have.

libvirt is outdated here, but xen, which qmemman uses, has correct information, see `xentop`.

---

For anyone that is facing this issue, I'd appreciate the following information:

- everything you can share to help us reproduce this issue
- How much time after boot, are you able to reproduce this issue?
- Have you suspended the system since you booted?
- Have you started heavy applications or HVMs (excluding sys-net and sys-usb)
- Have you attached devices? 
- Do you have paused qubes?
- Have you modified the properties `memory` or `maxmem`, and if so, to which number?
- If you have answered `yes` to one of the above, can you try to reboot and not do the same thing, and try to see if the issue persists?
- Are your qubes on Fedora or Debian, and which version?
- `qubes-prefs`
- `qvm-prefs $(qubes-prefs updatevm)
- In  `/etc/qubes/qmemman.conf`, increase log level from `30` to `10` and restart qmemman: `systemctl restart qubes-qmemman`, then later sharing those logs, `sudo journalctl -fu qubes-qmemman -n0 | tee qmemman.log`
- If you are using `htop`, you can check kernel threads with `F2 Setup` -> `Display options` -> and untick `Hide kernel threads`.
- If you are using `htop`, prefer `F4 Filter` over `F3 Search`, but if you prefer to show all relevant process, fine also
- When you see `xen-balloon` consuming a lot of CPU, is this only on one qube, or in dom0 and all other qubes?

### [issue_comments] zvva (NONE) at 2026-11-06T15:13:17Z

您好，邮件已收到！谢谢！
