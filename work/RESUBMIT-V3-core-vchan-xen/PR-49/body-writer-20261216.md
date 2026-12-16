# Defer opening libxenctrl outside dom0 [bug:low]

qrexec doesn't start in a qube with restricted privcmd. With main, `qvm-start` gives up after 150 s with "Cannot connect to qrexec agent". libvchan opens libxenctrl for every connection there, only to check the peer with EVTCHNOP_status, and privcmd blocks that hypercall. Default installs aren't affected, because Qubes OS enables unrestricted privcmd.

Keep the domctl checks and the @releaseDomain watch in dom0 ("control_d" in /proc/xen/capabilities), which opens libxenctrl at init as before, and so do stubdomains. Elsewhere, use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn when both the build headers and the running kernel support it. Otherwise, open libxenctrl on the first peer check, and fail the check if that isn't possible.

No upstream kernel has IOCTL_EVTCHN_STATUS yet, so today's builds compile that code out. I kept it so that qubes can stop opening privcmd at all once the kernel has it.

With restricted privcmd and no status ioctl, libvchan_is_open() can only rely on the ring flags, so a caller can keep waiting after the peer is destroyed.

Please check the dom0 detection. A missing /proc/xen/capabilities counts as "not dom0", since qubes don't mount xenfs.

QubesOS/qubes-issues#9717

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with Fedora 44 qubes, using RPMs of main and this branch, on the stock VM kernel and on one with the RFC ioctl. With restricted privcmd, main doesn't start the qube and this branch does, but with today's headers a caller was still waiting 60 s after its peer was killed. Normal use worked in every qube that booted, and dom0 behaved the same with either build, including cleanup after a qube is killed. I didn't test stubdomains, sys-gui, qubes with network, Debian or Arch templates, or the paths where /dev/xen/evtchn or libxenctrl can't be opened. Full logs are on the proof page: PROOF_URL

</details>

<details><summary>Before: main, restricted privcmd</summary>

```
qvm-start exit=1 after 153 s
[    2.713470] xen:xen_privcmd: No target domain found, blocking all hypercalls
Failed to start qubes-sysinit.service - Init Qubes Services settings.
```

</details>

<details><summary>After: this branch with RFC headers, kernel with the ioctl, restricted privcmd</summary>

```
qvm-start exit=0 after 7 s
qrexec-agent pid 623: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
caller exit=255 after 10 s (124 = still waiting at 60 s)
```

</details>

<details><summary>After: this branch with today's headers, restricted privcmd</summary>

```
qvm-start exit=0 after 7 s
qrexec-agent pid 619: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc, 2 /dev/xen/hypercall, 3 /dev/xen/privcmd,
caller exit=124 after 60 s (124 = still waiting at 60 s)
```

</details>

<details><summary>dom0: main, then this branch</summary>

```
qrexec-client -w 5 exit=125 after 5 s
after d1 kill: qrexec-daemon_gone=1372ms qubes-guid_gone=1372ms qubesdb-daemon_gone=1372ms xl_clean=1372ms
```

```
qrexec-client -w 5 exit=125 after 5 s
after d1 kill: qrexec-daemon_gone=1415ms qubes-guid_gone=1415ms qubesdb-daemon_gone=1415ms xl_clean=1415ms
```

</details>
