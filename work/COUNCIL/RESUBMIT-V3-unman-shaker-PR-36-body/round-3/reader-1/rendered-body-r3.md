A compromised qube that dom0 policy allows to use one repository in sys-git can clone or push any other repository there, because it controls the repository name on stdin. A client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push.

`git-qrexec` names the repository in both the qrexec call and stdin. Policy checks the call argument, which the dom0 prompt shows. `qubes.Git` serves the name from stdin without reading the argument. Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` served `secret`.

`qubes.Git` now exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. Calls without an argument now fail, but `git-qrexec` has sent matching names since f67aea1 (Nov 2022).

Reapply `git.install` after upgrading sys-git because `git.spec` applies it only on first install.

[collapsed: Testing and verification]

[collapsed: Before: main (commands shortened)]

[collapsed: After: this commit (same commands)]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.
