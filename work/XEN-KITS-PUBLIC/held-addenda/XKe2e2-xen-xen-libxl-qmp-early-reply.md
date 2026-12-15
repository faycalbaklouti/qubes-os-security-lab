
## Verdict confirmed, stays held (2026-12-15, lane XEN-KITS-PUBLIC, Claude Opus 5.5)

Not a security issue under Xen's policy: as tested the QMP peer was a server in dom0, which is trusted; the stub-domain case (QMP through vchan-socket-proxy) was not run. If a run shows the same abort from a stub domain's device model in a long-running libxl user such as libvirtd, redo this verdict. It stays held: the owner stopped new non-security submissions on
14 Dec, our reply to Jan Beulich (archive msg01030) promised not to send the other non-security Xen fixes, and
Xen takes no patches without a real person's Signed-off-by (msg01088). If the owner lifts the stop, it would go to
xen-devel as a bug report without a patch, never as this kit. Details: `XEN-KITS-PUBLIC/VERDICTS.md`.
