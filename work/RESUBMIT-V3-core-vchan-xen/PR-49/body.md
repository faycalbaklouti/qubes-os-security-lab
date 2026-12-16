qrexec doesn't start in a qube with restricted privcmd, which QubesOS/qubes-issues#9717 needs. `qvm-start` gives up after 150 s. libvchan opens libxenctrl per connection just to check the peer. Restricted privcmd blocks the EVTCHNOP_status hypercall. Current installs are unaffected because Qubes ships unrestricted privcmd.

dom0 and stubdomains still open libxenctrl at init. The domctl checks and @releaseDomain watch from #48 stay unchanged. dom0 is detected by "control_d" in /proc/xen/capabilities. Other qubes use IOCTL_EVTCHN_STATUS on /dev/xen/evtchn if the build headers and running kernel both support it. Otherwise they open libxenctrl on the first peer check. If they can't open it, the check fails instead of treating the peer as alive.

No upstream Linux has IOCTL_EVTCHN_STATUS yet. I sent it to xen-devel as an RFC on 11 Dec and have had no reply. Builds with today's headers omit the ioctl. With restricted privcmd, libvchan_is_open() then relies on ring flags alone. A caller can keep waiting after its peer is destroyed.

<details><summary><strong>Testing and verification</strong></summary>

I tested on a bare-metal Qubes OS 4.3.2 host (Xen 4.19.6) with Fedora 44 qubes. With restricted privcmd, qubes boot on this branch but not on main. Built with the RFC headers, its agents hold no privcmd fd, and a caller exits 10 s after its peer is killed. In every qube that booted, and in dom0, I copied data between qubes, made dom0 calls, opened a GUI window and shut down. dom0 matched main, including the peer-death handling from #48. I didn't test stubdomains, sys-gui, network qubes, other templates, or the paths where /dev/xen/evtchn or libxenctrl can't be opened. Full logs are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/QubesOS__qubes-core-vchan-xen__49-rev-866285a/README.md.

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
| revert | stock | restricted | no | - | - |

Branch with RFC headers, ioctl kernel, restricted privcmd:

```
qrexec-agent pid 623: /dev/xen fds:  1 /dev/xen/evtchn, 1 /dev/xen/gntalloc,
caller exit=255 after 10 s
```

main on the same kernel:

```
qvm-start exit=1 after 153 s
Failed to start qubes-sysinit.service - Init Qubes Services settings.
```

</details>

Related to QubesOS/qubes-issues#9717

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and tests on a Qubes OS 4.3.2 test host, with no step checked by hand.
