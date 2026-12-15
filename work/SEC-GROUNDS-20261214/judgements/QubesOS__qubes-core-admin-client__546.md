# QubesOS/qubes-core-admin-client#546

qvm-template: accept only regular files from template packages [sec:low]

Decision: left as is.

First two paragraphs state the boundary (a template package shouldn't read or change dom0 files because qvm-template runs no package scripts), the effect (a dom0 file copied into the template or truncated, with the dom0 user's rights) and the precondition (signed by an enabled template repo key or a local --nogpgcheck RPM; a compromised UpdateVM alone can't).
