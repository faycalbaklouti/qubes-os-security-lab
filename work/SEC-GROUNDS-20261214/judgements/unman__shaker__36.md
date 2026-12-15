# unman/shaker#36

git: serve only the repository named in the qrexec call [sec:mid]

Decision: left as is.

First paragraph says a qube allowed only qubes.Git+public can clone and push every repository in sys-git, because the service ignores the qrexec argument that dom0 policy checked; the one-line reproducer and the bare-metal test follow.
