Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`. dnf refuses to install `gh`: `Transaction failed: Signature verification failed`. Only that state fails; the others still run.

The bundled `gh.asc` holds only GitHub CLI key 23F3D4EA75716059, which expired on 2026-09-05. Current `gh` packages are signed with GitHub's newer key 5612B36462313325. `gpgkey` in `gh-cli.repo` points to the same expired key on keyserver.ubuntu.com, so dnf's import also fails.

Replace both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc, and point `gpgkey` in both `gh-cli.repo` files at that URL. Both files match GitHub's copies byte for byte, so one SHA-256 check per file suffices. The keyring contains both keys.

Keyring checksum and fingerprints:

| | |
|---|---|
| SHA-256 of new `gh.asc` and GitHub's keyring | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| Old key, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| New key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.
