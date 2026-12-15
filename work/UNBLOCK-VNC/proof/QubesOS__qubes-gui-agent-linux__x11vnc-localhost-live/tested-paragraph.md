Tested on Qubes OS 4.3.2 (Xen 4.19.6, nested lab) in a qube set up like `sys-gui-vnc` by the salt
formula (Fedora 44, `qubes-gui-vnc-4.3.21`, lightdm, SELinux enforcing), booted fresh for each run with
a NetVM attached. Stock x11vnc listens on `0.0.0.0:5900` and `[::]:5900`; with this change it listens on
`127.0.0.1:5900` and `[::1]:5900`. With port 5900 opened in the qube's firewall, the NetVM gets a VNC
session with no password on stock and `Connection refused` with the change; with the firewall as shipped
both time out. `qvm-connect-tcp 5900:<qube>:5900` from a second qube reaches the lightdm login screen in
both runs. Full record: <PROOF_URL>
