Applying `qubes-doc.install` or `qubes-builder.install` fails at `pkg.installed`. dnf refuses to install `gh`: `Transaction failed: Signature verification failed`. Only that state fails; the others still run.

The bundled `gh.asc` holds only GitHub CLI key 23F3D4EA75716059, which expired on 2026-09-05. Current `gh` packages are signed with GitHub's newer key 5612B36462313325. `gpgkey` in `gh-cli.repo` points to the same expired key on keyserver.ubuntu.com, so dnf's import also fails.

Replace both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc, and point `gpgkey` in both `gh-cli.repo` files at that URL. Both files match GitHub's copies byte for byte, so one SHA-256 check per file suffices. The keyring contains both keys.

Keyring checksum and fingerprints:

| | |
|---|---|
| SHA-256 of new `gh.asc` and GitHub's keyring | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| Old key, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| New key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I applied both install states with `qubesctl` to throwaway Fedora 44 qubes. Both fail at `gh` on `main` with `Signature verification failed`. On this branch both install `gh` 2.107.0 and import the new key. I also ran the formula's two steps (`rpm --import` of `gh.asc`, then `dnf install gh`) in Fedora 42, 43 and 44 containers. They fail on `main` and work on this branch even without `rpm --import`, since dnf fetches the keyring from the new `gpgkey` URL. Fedora 44 still has two unrelated package-name failures: `nodejs` in qubes-doc and `pacman-key` in qubes-builder. I didn't run the states live on the formulas' templates (`fedora-42`, `fedora-43-minimal`) or test `create` and `clone`. Full logs: PROOF_URL.

</details>

<details><summary>Decisive lines</summary>

The formula's two steps in a Fedora 44 qube (output shortened):

```
# main
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Transaction failed: Signature verification failed.
OpenPGP check for package "gh-2.107.0-1.x86_64" (...) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?

# this branch
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Complete!
$ gh --version
gh version 2.107.0 (2026-12-10)
```

The state, `qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install`:

```
# main
            ID: qubes-doc_install
        Result: False
                      Transaction failed: Signature verification failed.
# this branch
gh version 2.107.0 (2026-12-10)
gpg-pubkey-7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8 GitHub CLI <opensource+cli@github.com> public key
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.
