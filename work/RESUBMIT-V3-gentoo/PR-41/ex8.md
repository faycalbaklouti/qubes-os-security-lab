Title: Rebuild qubes-gui-agent if xorg-server slot changes

By declaring a := dependency on xorg-server, we tell portage that qubes-gui-agent needs to be rebuilt if xorg-server is updated. This mirrors the behavior seen by other x11-drivers.

See QubesOS/qubes-issues#7228
