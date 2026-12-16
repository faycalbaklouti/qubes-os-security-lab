The qubes-doc and qubes-builder formulas can no longer install the GitHub CLI. When their install states run, dnf rejects the gh package with "Signature verification failed", and gh is not installed.

The bundled gh.asc only has GitHub CLI key 23F3D4EA75716059, which expired on 2026-09-05. Current gh packages are signed with 5612B36462313325. The gpgkey line in gh-cli.repo points at the same old key on keyserver.ubuntu.com, so the key dnf falls back to doesn't help either.

This replaces both gh.asc files with https://cli.github.com/packages/githubcli-archive-keyring.asc, and points gpgkey in both gh-cli.repo files at the same URL. Both files then match what GitHub publishes, including https://cli.github.com/packages/rpm/gh-cli.repo.

<details><summary><strong>Testing and verification</strong></summary>

I applied qubes-doc.install and qubes-builder.install with qubesctl to throwaway Fedora 44 qubes on Qubes OS 4.3.2. On main both fail at gh with "Signature verification failed". With this branch both install gh 2.107.0 and import the new key, and the same holds for the formula's rpm --import and dnf install steps in Fedora 42, 43 and 44 containers. On Fedora 44 each state still reports one failed package, nodejs for qubes-doc and pacman-key for qubes-builder; those are package-name problems unrelated to the key. I didn't run it live on the formulas' own templates, and I didn't test the create and clone states.

Proof and full logs: PROOF_URL

</details>

<details><summary>Key data</summary>

| | |
|---|---|
| SHA-256 of the new `gh.asc` and of GitHub's keyring file | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| Old key, still in the keyring, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| New key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

</details>

<details><summary>Before: main</summary>

Throwaway Fedora 44 qube on Qubes OS 4.3.2, shortened to the result lines:

```
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Transaction failed: Signature verification failed.
OpenPGP check for package "gh-2.107.0-1.x86_64" (...) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
$ qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install
            ID: qubes-doc_install
        Result: False
                      Transaction failed: Signature verification failed.
```

</details>

<details><summary>After: this branch</summary>

The same commands. The state still reports `Result: False`, now only for nodejs, while gh is installed and the new key is imported:

```
$ rpm --import /etc/pki/rpm-gpg/gh.asc; dnf -y install gh
Complete!
$ gh --version
gh version 2.107.0 (2026-12-10)
$ qubesctl --skip-dom0 --targets=<qube> state.apply qubes-doc.install
            ID: qubes-doc_install
        Result: False
       Comment: The following packages failed to install/update: nodejs
$ gh --version; rpm -q gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n' | grep -i 'GitHub CLI'
gh version 2.107.0 (2026-12-10)
gpg-pubkey-7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8 GitHub CLI <opensource+cli@github.com> public key
```

</details>

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in Fedora containers without any manual check.
