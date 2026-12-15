Title: sys-git: per-repository policy rules do not limit which repository a qube can use

The README says a rule like `qubes.Git +REPO QUBE @anyvm ask default_target=sys-git` lets QUBE use REPO "but no other". That isn't what happens. A qube allowed only `qubes.Git+REPO` can clone and push every repository in sys-git.

`git-qrexec` puts the repository name in two places: the qrexec argument (`qubes.Git+$3`), which dom0 policy and the confirmation prompt see, and the first line on stdin. `qubes.Git` in sys-git ignores the argument and uses the name from stdin. A compromised client can ask for `qubes.Git+public` and send `git-upload-pack 3 secret`, or `git-receive-pack 3 secret` to push.

Reproducer from a qube allowed only `qubes.Git+public`:

```sh
printf 'git-upload-pack 3 secret\n0000' | qrexec-client-vm sys-git qubes.Git+public | head -c 200
```

Expected: refused. Actual: the ref advertisement of `secret`.

I checked this with real git 2.39 against `git/qubes.Git` from `963a992`, with a stand-in for the qrexec hop that applies the README's per-repository rule. Clone and force-push into the other repository both worked. Not tested on a live Qubes system. A one-line fix is in #PR.

Written with AI assistance.
