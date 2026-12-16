`ssh-add` in a qube can't use the agent on Qubes 4.1 and later. It reports `communication with agent failed`, and the unikernel logs `Wrong prefix` for every call from a qube.

Since Qubes 4.1, qrexec sends `QUBESRPC qubes.SshAgent+ <source>` even without an argument (QubesOS/qubes-core-qrexec@8462c4cb). The handler required a space after `qubes.SshAgent`.

The handler now accepts `+` or a space after the service name. Raw `qrexec-client` calls from dom0 still use the space. The handler still rejects other services with the same prefix. Commands shorter than the prefix now get `Wrong prefix` instead of raising `Invalid_argument`.

#19 stays open for the missing message length check.

[collapsed: Testing and verification]

[collapsed: master]

[collapsed: this branch]

Related to #19

Written with AI assistance: AI models found the bug, wrote and reviewed the patch and this text, and ran the builds and tests on Qubes OS 4.3.2, with no step done by hand.
