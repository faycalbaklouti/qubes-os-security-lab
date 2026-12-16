A compromised qube that dom0 policy allows to use one repository in sys-git can clone or push any other repository there, because it controls the repository name on stdin. On Qubes OS 4.3.2, a client allowed only `qubes.Git+public` read a file from `secret` and replaced its history with a force-push.

`git-qrexec` names the repository twice: in the qrexec call (`qubes.Git+REPO`), which policy checks and the dom0 prompt shows, and on stdin. `qubes.Git` serves the name from stdin and never reads the argument.  Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` in the prompt served `secret`.

`qubes.Git` now exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. The shipped `git-qrexec` already sends the same name in both places.  A call without an argument is now refused, but `git-qrexec` has sent one since f67aea1 (Nov 2022).

After upgrading, reapply `git.install` to update an existing sys-git. `git.spec` applies it only on first install.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 without any manual check.
