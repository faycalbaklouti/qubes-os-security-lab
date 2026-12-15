# Tracker notes from RESUBMIT-CODE-unman-shaker-w2 (non-security, not for a PR)

## unman/shaker qubes-builder and qubes-doc: Salt reports a failed package that dnf did install

What breaks: after `qubes-builder.install`, Salt's `pkg.installed` state reports "The following packages failed to install/update: pacman-key", and on Fedora 44 `qubes-doc.install` reports the same for `nodejs`. The state ends as failed although dnf installed what was asked.

Why: both lists name something that isn't a package name. `pacman-key` is a command in the `pacman` package on Fedora 42, 43 and 44 (dnf resolves it through the file, `repoquery --whatprovides pacman-key` finds no package). `nodejs` is a package name on Fedora 42 and 43; on Fedora 44 it is only a provide of `nodejs22`. Salt checks the result by package name, so it reports both as failed. `pacman` is already in the qubes-builder list; `qubes-doc` builds on `fedora-42`, where `nodejs` is fine.

How to see it: with the gh key fixed (unman/shaker#37), `qubesctl --skip-dom0 --targets=<template clone> state.apply qubes-builder.install` on a clone of `fedora-43-minimal`; the result line for `qubes-builder_install` names `pacman-key`. On main the signature failure for gh hides it.

Possible fix (not prepared): drop `pacman-key` from `qubes-builder/install.sls`, because `pacman` provides the command.

Evidence: `PR-37/logs/package-names.txt` (dnf resolution of both lists on Fedora 42, 43 and 44 and `repoquery --whatprovides`), the 12 Dec live logs in `proofs/unman__shaker__gh-signing-key/logs/state-qubes-*-patched.log`, and this lane's template run (`PR-37/logs/live-templates/`).

Status: non-security and not reported by a user, so it stays here (user decision of 14 Dec and marmarek's qubes-devel request).
