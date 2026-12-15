Title: qubes-builder, qubes-doc: update GitHub CLI signing key

Applying the `qubes-builder.install` or `qubes-doc.install` state fails now, because `dnf` rejects the `gh` package: `Transaction failed: Signature verification failed`. The bundled `gh.asc` only has GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05, and current packages are signed with a new key.

This replaces both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc. It also points `gpgkey` in both `gh-cli.repo` files at that URL, which is what GitHub's own `gh-cli.repo` uses. To check the key blob without trusting this PR:

| | |
|---|---|
| sha256 of the new `gh.asc` (= GitHub's keyring file, 12 Dec 2026) | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| old key, kept in the keyring, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| new key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

Tested on Qubes OS 4.3.2 (bare metal), applying the formula's real states with `qubesctl` from main (`963a992`) and from this branch to throwaway `fedora-44-xfce` qubes, gh 2.107.0:

| | main | this PR |
|---|---|---|
| `qubesctl ... state.apply qubes-doc.install` | `Transaction failed: Signature verification failed`, nothing installed | `gh` installed, `gh version 2.107.0` |
| `qubesctl ... state.apply qubes-builder.install` | same failure | `gh` installed |
| `dnf install gh` with the formula's repo files | same failure | `Complete!` |

On Fedora 44 the `pkg.installed` step still reports one failed package after this PR: `nodejs` for qubes-doc (the `nodejs22-*` packages did get installed) and `pacman-key` for qubes-builder. Neither is related to the key. The formulas create Fedora 43 templates; I applied the install states to Fedora 44 AppVMs instead and didn't test Fedora 43 or the `create`/`clone` states.

<details><summary><code>dnf install gh</code> with the formula's two files: main, then this PR</summary>

```
+ [e2e-k1b-gh] rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh >/dev/null && rpm -e gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; rpm -q gh; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -ci github
package gh is not installed
0
  (rc=1)
+ [e2e-k1b-gh] sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; gpg --show-keys --with-colons /etc/pki/rpm-gpg/gh.asc 2>/dev/null | grep -E "^(pub|fpr)" | cut -d: -f1,2,5,6,7,10 | paste - -
ccae5365d2f4c335dcdf6d39e72ca8910c371e6f26b54614ff165588a9fdc1a1  /etc/pki/rpm-gpg/gh.asc
[gh-cli]
name=packages for the GitHub CLI
baseurl=https://cli.github.com/packages/rpm
enabled=1
gpgcheck=1
gpgkey=https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x23F3D4EA75716059
pub:e:23F3D4EA75716059:1662463626:1788612228:	fpr:::::2C6106201985B60E6C7AC87323F3D4EA75716059
fpr:::::5700BAB26C8DE75F3EE323FEE5FAF19590714157	
  (rc=0)
=== [stock] the formula's step: rpm --import /etc/pki/rpm-gpg/gh.asc
+ [e2e-k1b-gh] rpm --import /etc/pki/rpm-gpg/gh.asc; echo import-rc=$?
warning: Certificate 23F3D4EA75716059:
  The certificate is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
  Subkey 23F3D4EA75716059 is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
  Certificate does not have any usable signing keys
import-rc=0
  (rc=0)
=== [stock] dnf install gh
+ [e2e-k1b-gh] timeout 1200 dnf -y --setopt=install_weak_deps=False install gh > /tmp/dnf.out 2>&1; echo "dnf-rc=$?"; grep -vE "MiB/s|KiB/s|B/s \|" /tmp/dnf.out | tail -15; gh --version 2>&1 | head -1; rpm -q gh
dnf-rc=1
 Installing:         6 packages

Total size of inbound packages is 24 MiB. Need to download 24 MiB.
After this operation, 87 MiB extra will be used (install 87 MiB, remove 0 B).
>>> Curl error (28): Timeout was reached for https://fr2.rpmfind.net/linux/fedora/linux/updates/44/Everything/x86_64/Packages/g/git-core-doc-2.56.1-1.fc44.noarch.rpm [Connection timed out after 30000 milliseconds] - https://fr2.rpmfind.net/linux/fedora/linux/updates/44/Everything/x86_64/Packages/g/git-core-doc-2.56.1-1.fc44.noarch.rpm
--------------------------------------------------------------------------------
Running transaction
--------------------------------------------------------------------------------
Importing OpenPGP key 0x75716059:
 UserID     : "GitHub CLI <opensource+cli@github.com>"
 Fingerprint: 2C6106201985B60E6C7AC87323F3D4EA75716059
 From       : https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x23F3D4EA75716059
The key was successfully imported.
Transaction failed: Signature verification failed.
OpenPGP check for package "gh-2.107.0-1.x86_64" (/var/cache/libdnf5/gh-cli-514f8955f024cc0d/packages/gh_2.107.0_linux_amd64.rpm) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
/bin/bash: line 1: gh: command not found
package gh is not installed
  (rc=1)
```

```
+ [e2e-k1b-gh] rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh >/dev/null && rpm -e gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; rpm -q gh; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -ci github
warning: erasing gpg-pubkey packages is deprecated; use rpmkeys --delete 2c6106201985b60e6c7ac87323f3d4ea75716059
package gh is not installed
0
  (rc=1)
+ [e2e-k1b-gh] sha256sum /etc/pki/rpm-gpg/gh.asc; cat /etc/yum.repos.d/gh-cli.repo; gpg --show-keys --with-colons /etc/pki/rpm-gpg/gh.asc 2>/dev/null | grep -E "^(pub|fpr)" | cut -d: -f1,2,5,6,7,10 | paste - -
cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd  /etc/pki/rpm-gpg/gh.asc
[gh-cli]
name=packages for the GitHub CLI
baseurl=https://cli.github.com/packages/rpm
enabled=1
gpgcheck=1
gpgkey=https://cli.github.com/packages/githubcli-archive-keyring.asc
pub:e:23F3D4EA75716059:1662463626:1788612228:	fpr:::::2C6106201985B60E6C7AC87323F3D4EA75716059
fpr:::::5700BAB26C8DE75F3EE323FEE5FAF19590714157	pub:-:5612B36462313325:1775559160::
fpr:::::7F38BBB59D064DBCB3D84D725612B36462313325	fpr:::::B84252FAAA164D9EBEA2E2C1F4CAB2C46C97E579
  (rc=0)
=== [patched] the formula's step: rpm --import /etc/pki/rpm-gpg/gh.asc
+ [e2e-k1b-gh] rpm --import /etc/pki/rpm-gpg/gh.asc; echo import-rc=$?
warning: Certificate 23F3D4EA75716059:
  The certificate is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
  Subkey 23F3D4EA75716059 is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
  Certificate does not have any usable signing keys
import-rc=0
  (rc=0)
=== [patched] dnf install gh
+ [e2e-k1b-gh] timeout 1200 dnf -y --setopt=install_weak_deps=False install gh > /tmp/dnf.out 2>&1; echo "dnf-rc=$?"; grep -vE "MiB/s|KiB/s|B/s \|" /tmp/dnf.out | tail -15; gh --version 2>&1 | head -1; rpm -q gh
dnf-rc=0

Transaction Summary:
 Installing:         6 packages

Total size of inbound packages is 24 MiB. Need to download 0 B.
After this operation, 87 MiB extra will be used (install 87 MiB, remove 0 B).
>>> Already downloaded
>>> Already downloaded
>>> Already downloaded
>>> Already downloaded
>>> Already downloaded
>>> Already downloaded
--------------------------------------------------------------------------------
Running transaction
Complete!
gh version 2.107.0 (2026-12-10)
gh-2.107.0-1.x86_64
  (rc=0)
```

</details>

<details><summary><code>state.apply qubes-doc.install</code>: main, then this PR (result lines; full Salt output in the proof)</summary>

```
=== [stock] qubesctl --skip-dom0 --targets=e2e-k1b-gh state.apply qubes-doc.install
qubesctl-rc=20
            ID: /etc/yum.repos.d/gh-cli.repo
        Result: True
       Comment: File /etc/yum.repos.d/gh-cli.repo updated
            ID: /etc/pki/rpm-gpg/gh.asc
        Result: True
       Comment: File /etc/pki/rpm-gpg/gh.asc updated
            ID: rpm --import /etc/pki/rpm-gpg/gh.asc
        Result: True
       Comment: Command "rpm --import /etc/pki/rpm-gpg/gh.asc" run
            ID: qubes-doc_install
        Result: False
       Comment: Error occurred installing package(s). Additional info follows:
                    - Running as unit: run-p2550-i2551.scope; invocation ID: 11371861efbc4e2b8ec1270458d3d8c9
                      The following OpenPGP key (0x75716059) is about to be removed:
                      Total size of inbound packages is 120 MiB. Need to download 120 MiB.
                      [68/68] Total                           100% |   2.8 MiB/s | 120.0 MiB |  00m43s
                      [69/69] Total                           100% |   2.8 MiB/s | 120.0 MiB |  00m43s
                      Importing OpenPGP key 0x75716059:
                      Transaction failed: Signature verification failed.
                      OpenPGP check for package "gh-2.107.0-1.x86_64" (/var/cache/libdnf5/gh-cli-514f8955f024cc0d/packages/gh_2.107.0_linux_amd64.rpm) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
  Succeeded: 3 (changed=3)
  Failed:    1
  Total states run:     4
  Total run time:  51.978 s
```

```
=== [patched] qubesctl --skip-dom0 --targets=e2e-k1b-gh state.apply qubes-doc.install
qubesctl-rc=20
            ID: /etc/yum.repos.d/gh-cli.repo
        Result: True
       Comment: File /etc/yum.repos.d/gh-cli.repo updated
            ID: /etc/pki/rpm-gpg/gh.asc
        Result: True
       Comment: File /etc/pki/rpm-gpg/gh.asc updated
            ID: rpm --import /etc/pki/rpm-gpg/gh.asc
        Result: True
       Comment: Command "rpm --import /etc/pki/rpm-gpg/gh.asc" run
            ID: qubes-doc_install
        Result: False
       Comment: The following packages failed to install/update: nodejs
  Succeeded: 3 (changed=4)
  Failed:    1
  Total states run:     4
  Total run time:  61.359 s
+ [e2e-k1b-gh] gh --version 2>&1 | head -1; rpm -q gh podman ruby nodejs; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -i github
gh version 2.107.0 (2026-12-10)
gh-2.107.0-1.x86_64
podman-5.8.11-1.fc44.x86_64
ruby-4.0.10-41.fc44.x86_64
package nodejs is not installed
7f38bbb59d064dbcb3d84d725612b36462313325 GitHub CLI <opensource+cli@github.com>
  (rc=0)
```

</details>

<details><summary><code>state.apply qubes-builder.install</code> (second run, separate qube): main, then this PR (excerpt; full output in the proof)</summary>

```
+ qubesctl --skip-dom0 --show-output --targets=e2e-k1b2-ghtpl state.apply qubes-builder.install   (main)
[...]
            ID: qubes-builder_install
      Function: pkg.installed
        Result: False
       Comment: Error occurred installing package(s). Additional info follows:
[...]
                      Transaction failed: Signature verification failed.
                      OpenPGP check for package "gh-2.107.0-1.x86_64" (/var/cache/libdnf5/gh-cli-514f8955f024cc0d/packages/gh_2.107.0_linux_amd64.rpm) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
[...]
  Summary for e2e-k1b2-ghtpl
  ------------
  Succeeded: 3 (changed=3)
  Failed:    1
```

```
+ qubesctl --skip-dom0 --show-output --targets=e2e-k1b2-ghtpl state.apply qubes-builder.install   (this PR)
[...]
            ID: qubes-builder_install
      Function: pkg.installed
        Result: False
       Comment: The following packages failed to install/update: pacman-key
[...]
  Summary for e2e-k1b2-ghtpl
  ------------
  Succeeded: 3 (changed=4)
  Failed:    1
[...]
+ [e2e-k1b2-ghtpl] gh --version; rpm -q gh mock createrepo_c fedpkg reprepro podman rpm-sign; rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{SUMMARY}\n" | grep -i "GitHub CLI"
gh version 2.107.0 (2026-12-10)
https://github.com/cli/cli/releases/tag/v2.107.0
gh-2.107.0-1.x86_64
mock-6.9-1.fc44.noarch
createrepo_c-1.2.6-1.fc44.x86_64
fedpkg-1.48-1.fc44.noarch
reprepro-5.4.4-6.fc44.x86_64
podman-5.8.11-1.fc44.x86_64
rpm-sign-6.0.2-1.fc44.x86_64
gpg-pubkey-7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8 GitHub CLI <opensource+cli@github.com> public key
```

</details>

Commands and full output: <PROOF_URL>

Written with AI assistance.
