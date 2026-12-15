Title: git: serve only the repository named in the qrexec call

Fixes #ISSUE. `qubes.Git` took the repository name from stdin and ignored the qrexec argument, so the per-repository policy rules in `git/README.md` did not limit anything. A qube allowed `qubes.Git+public` could clone or push any repository in sys-git.

The service now exits when the name on stdin differs from `QREXEC_SERVICE_ARGUMENT`. The shipped `git-qrexec` already sends the same name in both places, so normal clones and pushes don't change.

Tested with real git 2.39 in a Debian 12 container, using a stand-in for the qrexec hop that allows only `qubes.Git+public`:

| Case | main | this PR |
|---|---|---|
| clone and push `public` with the shipped `git-qrexec` | works | works |
| clone `secret` with the shipped `git-qrexec` | denied by policy | denied by policy |
| ask for `qubes.Git+public`, name `secret` on stdin, clone | gets `secret` | refused |
| same, force-push | overwrites `secret` | refused |

Not tested on a live Qubes system.

Written with AI assistance.
