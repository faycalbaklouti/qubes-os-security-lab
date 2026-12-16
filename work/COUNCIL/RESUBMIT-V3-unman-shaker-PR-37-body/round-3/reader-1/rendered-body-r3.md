The qubes-doc and qubes-builder formulas can no longer install the GitHub CLI. dnf rejects gh with "Signature verification failed".

The bundled gh.asc only has GitHub CLI key 23F3D4EA75716059, which expired on 2026-09-05. Current gh packages are signed with 5612B36462313325. dnf falls back to the same expired key via gpgkey in gh-cli.repo on keyserver.ubuntu.com.

Replace both gh.asc files with https://cli.github.com/packages/githubcli-archive-keyring.asc and point gpgkey in both gh-cli.repo files at that URL. Both files then match what GitHub publishes, including https://cli.github.com/packages/rpm/gh-cli.repo.

[collapsed: Testing and verification]

[collapsed: Key data]

[collapsed: Before: main]

[collapsed: After: this branch]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.
