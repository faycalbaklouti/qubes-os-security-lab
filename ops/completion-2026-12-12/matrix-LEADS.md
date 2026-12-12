Unconfirmed leads being checked (not findings, may turn out wrong):
- Linux privcmd: two fixes still need a reproduction from a real PVH guest before an RFC goes out.
- quBSD: `_is_x11_app` inspects the jail root with the host's chroot instead of jexec. Seen only in the source so far; needs a live FreeBSD/quBSD run.
- Nested labs: HVM sys-net on the QSB-129 VM kernel 6.18.66 stalls early in boot under heavy host load. It boots fine on bare metal, so this is probably the lab, not the kernel.
