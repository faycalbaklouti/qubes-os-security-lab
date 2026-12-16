qrexec doesn't start in a qube with restricted privcmd, which QubesOS/qubes-issues#9717 needs. `qvm-start` gives up after 150 s. libvchan opens libxenctrl for every connection in the qube, only to check the peer with EVTCHNOP_status, and restricted privcmd blocks that hypercall. Qubes ships unrestricted privcmd today, so this blocks #9717 but doesn't break current installs.

This version is rewritten on top of #48. dom0 and stubdomains still open libxenctrl at init, so #48's domctl checks and @releaseDomain watch don't change. dom0 is detected by "control_d" in /proc/xen/capabilities. Other qubes use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn when both the build headers and the running kernel support it. Otherwise they open libxenctrl on the first peer check. If they can't open it, the check fails instead of treating the peer as alive.

No upstream Linux has IOCTL_EVTCHN_STATUS yet. I sent it to xen-devel as an RFC on 11 Dec and have had no reply. Built against today's headers, the ioctl code is compiled out. In that case, with restricted privcmd, libvchan_is_open() can only rely on the ring flags, so a caller can keep waiting after its peer is destroyed.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a bare-metal Qubes OS 4.3.2 host (Xen 4.19.6) with Fedora 44 qubes. Each qube ran either the stock VM kernel or one with the RFC ioctl, with privcmd either unrestricted or restricted. With main, a qube with restricted privcmd doesn't boot. With this branch it boots. Built with the RFC headers, its agents hold no privcmd fd, and a caller exits 10 s after its peer is killed. In every qube that booted, and in dom0, I copied data between qubes, made dom0 calls, opened a GUI window and shut down. dom0 behaves the same as on main, including #48's peer-death handling. I didn't test stubdomains, sys-gui, network qubes, other templates, or the paths where /dev/xen/evtchn or libxenctrl can't be opened. Full logs are at PROOF_URL.

</details>

<details><summary>Results</summary>

| libvchan build | VM kernel | privcmd | boots | privcmd fds in agents | caller after peer killed |
|---|---|---|---|---|---|
| main | stock | unrestricted | yes | 4 | exits after 10 s |
| main | stock / ioctl | restricted | no | - | - |
| branch, today's headers | stock or ioctl | restricted | yes | 3, opened at first check | still waiting at 60 s |
| branch, today's headers | stock | unrestricted | yes | 4, opened at first check | exits after 10 s |
| branch, RFC headers | ioctl | restricted | yes | none | exits after 10 s |
| branch, RFC headers | ioctl | unrestricted | yes | none | exits after 10 s |

Branch with RFC headers, ioctl kernel, restricted privcmd:

```
qrexec-agent pid 623: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
caller exit=255 after 10 s
```

main on the same kernel:

```
qvm-start exit=1 after 153 s
Failed to start qubes-sysinit.service
```

</details>
