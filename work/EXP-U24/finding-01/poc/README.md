# Evidence for EXP-U24-01

| File | What it shows |
|---|---|
| `live-stubdom-vif.log` | Live run on bare-metal Qubes OS 4.3.2: the stubdomain of an HVM qube runs Linux 6.6.44 and holds a connected network frontend whose backend is the net qube. Script: `../../scripts/live1.sh`. |
| `sd1-stubdom-kernel-vs-6.6.y.log` | XSA patches tested against the 6.6.44 tree, the 6.6.y release that carries each fix, and the Xen-path commits and CVEs after 6.6.44. Script: `../../scripts/sd1.py`. |
| `xsa544-frontend-check.out` | Why XSA-544 does not apply: only backends pass a xenbus device to the event code. |
| `sd2-netpath-cves-lead.log` | Unreviewed lead: CVEs fixed after 6.6.44 in the bridge, tun/tap, packet socket and net core code. Script: `../../scripts/sd2.py`. |

No crash was triggered and no exploit was written. To repeat the version check on any Qubes OS 4.3 dom0:

    rpm -q xen-hvm-stubdom-linux
    file /usr/libexec/xen/boot/qemu-stubdom-linux-kernel
    xl network-list <hvm-qube>-dm
