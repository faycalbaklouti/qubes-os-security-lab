### Unconfirmed leads (not findings, may turn out wrong)
- **quBSD:** `_is_x11_app` inspects the jail root with the host's chroot instead of jexec. Seen only in the source; needs a live FreeBSD/quBSD run.
- **Nested labs:** HVM sys-net on the QSB-129 VM kernel 6.18.66 stalls early in boot under heavy host load. It boots fine on bare metal, so this is probably the lab, not the kernel.
