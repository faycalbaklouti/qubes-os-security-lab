Title: qubes-builder, qubes-doc: update GitHub CLI signing key

Installing `gh` through the `qubes-builder` and `qubes-doc` states fails now. The bundled `gh.asc` only has GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05. Current packages are signed with the new key `7F38BBB59D064DBCB3D84D725612B36462313325`.

This replaces both `gh.asc` files with GitHub's current keyring (`https://cli.github.com/packages/githubcli-archive-keyring.asc`, which holds the old and the new key). It also points `gpgkey` in both `gh-cli.repo` files at that URL, matching the `gh-cli.repo` GitHub publishes.

Checked in a Fedora 41 container with rpm 4.20.1 and `gh_2.107.0_linux_amd64.rpm`:

```
rpm --import gh.asc && rpmkeys --checksig gh_2.107.0_linux_amd64.rpm
main:     digests SIGNATURES NOT OK
this PR:  digests signatures OK
```

Not tested by running the Salt states.

Written with AI assistance.
