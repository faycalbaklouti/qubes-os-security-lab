This adds path sanitization for qfile-copy and avoids relying on chroot and bind-mounts for security.  This is necessary for several reasons:

- It turns out that the bind-mount solution does not work in the presence of `MS_PRIVATE` mount namespaces.  These are created by Podman and `pam_namespace.so`.  If `pam_namespace.so` is in use, or if `~/QubesIncoming` (or a subdirectory) is bind-mounted into a Podman container, the vulnerability described in Qubes Security Bulletin 015 might be exploitable, at least in theory.  Flatpak and Snap do create new mount spaces but are not affected.
- Right now, symbolic links under `~/QubesIncoming` can point to anywhere.  This means that `echo > ~/QubesIncoming/untrustedqube/x` might overwrite `~/.profile` or something else bad.
- There is currently no restriction on allowed file names.  This means that Trojan Source-style attacks might be possible.
