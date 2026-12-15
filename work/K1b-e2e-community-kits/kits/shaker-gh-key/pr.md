Title: qubes-builder, qubes-doc: update GitHub CLI signing key

Applying the `qubes-builder.install` or `qubes-doc.install` state fails now, because `dnf` rejects the `gh` package: `Transaction failed: Signature verification failed`. The bundled `gh.asc` only has GitHub CLI key `23F3D4EA75716059`, which expired on 2026-09-05, and current packages are signed with a new key.

This replaces both `gh.asc` files with GitHub's current keyring, https://cli.github.com/packages/githubcli-archive-keyring.asc. It also points `gpgkey` in both `gh-cli.repo` files at that URL, which is what GitHub's own `gh-cli.repo` uses. To check the key blob without trusting this PR:

| | |
|---|---|
| sha256 of the new `gh.asc` (= GitHub's keyring file, 12 Dec 2026) | `cec6e9ed82d3949ca5f4428cc968b41ef5e7416cb3653cdfc2a421977663bbfd` |
| old key, kept in the keyring, expired 2026-09-05 | `2C61 0620 1985 B60E 6C7A  C873 23F3 D4EA 7571 6059` |
| new key, created 2026-04-07, signs current packages | `7F38 BBB5 9D06 4DBC B3D8  4D72 5612 B364 6231 3325` |

Tested on Qubes OS 4.3.2 (bare metal) in a throwaway `fedora-44-xfce` qube, applying the formula's real state with `qubesctl` from main (`963a992`) and from this branch, gh 2.107.0:

| | main | this PR |
|---|---|---|
| `qubesctl ... state.apply qubes-doc.install` | `Transaction failed: Signature verification failed`, nothing installed | `gh` installed, `gh version 2.107.0` |
| `qubesctl ... state.apply qubes-builder.install` | same failure | `gh` installed |
| `dnf install gh` with the formula's repo files | same failure | `Complete!` |

On Fedora 44 the `pkg.installed` step still reports one failed package after this PR: `nodejs` for qubes-doc (the `nodejs22-*` packages did get installed) and `pacman-key` for qubes-builder. Neither is related to the key, and the formulas target Fedora 43, which I didn't test.

Commands and full output: <PROOF_URL>

<details><summary>Before (main 963a992): rpm --import and dnf install gh with the formula files</summary>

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

</details>

<details><summary>After (this PR): same steps</summary>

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

<details><summary>Before: qubesctl state.apply qubes-doc.install (full Salt output)</summary>

```
e2e-k1b-gh:
  ----------
            ID: /etc/yum.repos.d/gh-cli.repo
      Function: file.managed
        Result: True
       Comment: File /etc/yum.repos.d/gh-cli.repo updated
       Started: 10:40:24.311545
      Duration: 41.266 ms
       Changes:   
                ----------
                diff:
                    New file
                mode:
                    0644
  ----------
            ID: /etc/pki/rpm-gpg/gh.asc
      Function: file.managed
        Result: True
       Comment: File /etc/pki/rpm-gpg/gh.asc updated
       Started: 10:40:24.352909
      Duration: 5.494 ms
       Changes:   
                ----------
                diff:
                    New file
                mode:
                    0644
  ----------
            ID: rpm --import /etc/pki/rpm-gpg/gh.asc
      Function: cmd.run
        Result: True
       Comment: Command "rpm --import /etc/pki/rpm-gpg/gh.asc" run
       Started: 10:40:24.360908
      Duration: 43.673 ms
       Changes:   
                ----------
                pid:
                    2510
                retcode:
                    0
                stderr:
                    warning: Certificate 23F3D4EA75716059:
                      The certificate is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
                      Subkey 23F3D4EA75716059 is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
                      Certificate does not have any usable signing keys
                stdout:
  ----------
            ID: qubes-doc_install
      Function: pkg.installed
        Result: False
       Comment: Error occurred installing package(s). Additional info follows:
                
                errors:
                    - Running as unit: run-p2550-i2551.scope; invocation ID: 11371861efbc4e2b8ec1270458d3d8c9
                      Updating and loading repositories:
                      Last metadata expiration check: 0:00:02 ago on 2026-12-12 10:40:28.
                      Repositories loaded.
                      The following OpenPGP key (0x75716059) is about to be removed:
                       Reason     : Expired on 2026-09-05 12:43:48
                       UserID     : "GitHub CLI <opensource+cli@github.com>"
                       Fingerprint: 2C6106201985B60E6C7AC87323F3D4EA75716059
                      
                      As a result, installing packages signed with this key will fail.
                      It is recommended to remove the expired key to allow importing
                      an updated key. This might leave already installed packages unverifiable.
                      
                      The system will now proceed with removing the key.
                      Key 0x75716059 was successfully removed.
                      Package                       Arch   Version                      Repository      Size
                      Installing:
                       gh                           x86_64 0:2.107.0-1                  gh-cli      40.2 MiB
                       nodejs22                     x86_64 1:22.23.4-5.fc44             updates    304.9 KiB
                       podman                       x86_64 5:5.8.11-1.fc44              updates     49.3 MiB
                       podman-compose               noarch 0:1.6.0-1.fc44               updates    764.0 KiB
                       ruby                         x86_64 0:4.0.10-41.fc44             updates     97.9 KiB
                       ruby-devel                   x86_64 0:4.0.10-41.fc44             updates      1.6 MiB
                       zlib-ng-compat-devel         x86_64 0:2.3.3-3.fc44               fedora     107.0 KiB
                      Installing dependencies:
                       aardvark-dns                 x86_64 2:1.17.1-1.fc44              updates      2.3 MiB
                       catatonit                    x86_64 0:0.2.1-5.fc44               fedora     788.3 KiB
                       cmake-filesystem             x86_64 0:4.3.0-1.fc44               fedora       0.0   B
                       composefs-libs               x86_64 0:1.0.8-5.fc44               fedora     142.1 KiB
                       conmon                       x86_64 2:2.2.1-2.fc44               fedora     183.2 KiB
                       container-selinux            noarch 4:2.251.0-1.fc44             updates     75.7 KiB
                       containers-common            noarch 5:0.67.2-1.fc44              updates    134.0 KiB
                       containers-common-extra      noarch 5:0.67.2-1.fc44              updates      0.0   B
                       criu                         x86_64 0:4.3.1-1.fc44               updates      1.8 MiB
                       crun                         x86_64 0:1.30-1.fc44                updates    634.4 KiB
                       libbsd                       x86_64 0:0.12.2-7.fc44              fedora     423.0 KiB
                       libmd                        x86_64 0:1.3.0-1.fc44               updates    131.6 KiB
                       libnet                       x86_64 0:1.3-7.fc44                 fedora     144.3 KiB
                       libuv                        x86_64 1:1.52.1-2.fc44              updates    593.1 KiB
                       netavark                     x86_64 2:1.17.2-1.fc44              fedora       8.9 MiB
                       nodejs22-bin                 noarch 1:22.23.4-5.fc44             updates    142.1 KiB
                       nodejs22-libs                x86_64 1:22.23.4-5.fc44             updates     79.2 MiB
                       nodejs22-npm-bin             noarch 1:22.23.4-5.fc44             updates     12.7 KiB
                       passt                        x86_64 0:0^20261002.gcba3570-1.fc44 updates      1.6 MiB
                       passt-selinux                noarch 0:0^20261002.gcba3570-1.fc44 updates    378.0 KiB
                       podman-sequoia               x86_64 0:0.3.2-2.fc44               updates      7.0 MiB
                       python3-dotenv               noarch 0:1.2.2-1.fc44               updates    149.4 KiB
                       qemu-user-static-aarch64     x86_64 2:10.2.2-1.fc44              fedora      15.2 MiB
                       qemu-user-static-alpha       x86_64 2:10.2.2-1.fc44              fedora       4.2 MiB
                       qemu-user-static-arm         x86_64 2:10.2.2-1.fc44              fedora      10.9 MiB
                       qemu-user-static-hexagon     x86_64 2:10.2.2-1.fc44              fedora       6.0 MiB
                       qemu-user-static-hppa        x86_64 2:10.2.2-1.fc44              fedora       4.2 MiB
                       qemu-user-static-loongarch64 x86_64 2:10.2.2-1.fc44              fedora       4.9 MiB
                       qemu-user-static-m68k        x86_64 2:10.2.2-1.fc44              fedora       4.4 MiB
                       qemu-user-static-microblaze  x86_64 2:10.2.2-1.fc44              fedora       8.3 MiB
                       qemu-user-static-mips        x86_64 2:10.2.2-1.fc44              fedora      31.4 MiB
                       qemu-user-static-or1k        x86_64 2:10.2.2-1.fc44              fedora       4.1 MiB
                       qemu-user-static-ppc         x86_64 2:10.2.2-1.fc44              fedora      15.3 MiB
                       qemu-user-static-riscv       x86_64 2:10.2.2-1.fc44              fedora      11.1 MiB
                       qemu-user-static-s390x       x86_64 2:10.2.2-1.fc44              fedora       4.6 MiB
                       qemu-user-static-sh4         x86_64 2:10.2.2-1.fc44              fedora       8.4 MiB
                       qemu-user-static-sparc       x86_64 2:10.2.2-1.fc44              fedora      13.0 MiB
                       qemu-user-static-x86         x86_64 2:10.2.2-1.fc44              fedora       9.7 MiB
                       qemu-user-static-xtensa      x86_64 2:10.2.2-1.fc44              fedora      14.7 MiB
                       ruby-default-gems            noarch 0:4.0.10-41.fc44             updates     61.5 KiB
                       ruby-libs                    x86_64 0:4.0.10-41.fc44             updates     15.4 MiB
                       rubygem-irb                  noarch 0:1.16.0-41.fc44             updates    342.3 KiB
                       rubygem-json                 x86_64 0:2.19.9-1.fc44              updates    253.2 KiB
                       rubygem-psych                x86_64 0:5.3.1-41.fc44              updates    141.5 KiB
                       rubygem-rbs                  x86_64 0:3.10.0-41.fc44             updates      5.8 MiB
                       rubygems                     noarch 0:4.0.22-1.fc44              updates      1.7 MiB
                       rubypick                     noarch 0:1.1.1-24.fc44              fedora       4.4 KiB
                       shadow-utils-subid           x86_64 2:4.19.0-7.fc44              updates     50.0 KiB
                      Installing weak dependencies:
                       composefs                    x86_64 0:1.0.8-5.fc44               fedora     167.7 KiB
                       criu-libs                    x86_64 0:4.3.1-1.fc44               updates     97.7 KiB
                       fuse-overlayfs               x86_64 0:1.17-1.fc44                updates    135.9 KiB
                       nodejs22-docs                noarch 1:22.23.4-5.fc44             updates     49.8 MiB
                       nodejs22-full-i18n           x86_64 1:22.23.4-5.fc44             updates     31.6 MiB
                       nodejs22-npm                 noarch 1:10.9.9-1.22.23.4.5.fc44    updates      8.2 MiB
                       python3-dotenv+cli           noarch 0:1.2.2-1.fc44               updates    165.0   B
                       qemu-user-static             x86_64 2:10.2.2-1.fc44              fedora      44.4 KiB
                       ruby-bundled-gems            x86_64 0:4.0.10-41.fc44             updates      2.7 MiB
                       rubygem-bigdecimal           x86_64 0:4.0.1-41.fc44              updates    157.5 KiB
                       rubygem-bundler              noarch 0:4.0.20-41.fc44             updates      1.5 MiB
                       rubygem-io-console           x86_64 0:0.8.2-41.fc44              updates     33.2 KiB
                       rubygem-rdoc                 noarch 0:7.0.4-41.fc44              updates      2.2 MiB
                      
                      Transaction Summary:
                       Installing:        68 packages
                      
                      Total size of inbound packages is 120 MiB. Need to download 120 MiB.
                      After this operation, 488 MiB extra will be used (install 488 MiB, remove 0 B).
                      [ 1/68] gh-0:2.107.0-1.x86_64           100% |   6.4 MiB/s |  15.2 MiB |  00m02s
                      [ 2/68] ruby-0:4.0.10-41.fc44.x86_64    100% |  11.8 KiB/s |  43.5 KiB |  00m04s
                      [ 3/68] ruby-devel-0:4.0.10-41.fc44.x86 100% | 868.6 KiB/s | 330.1 KiB |  00m00s
                      [ 4/68] zlib-ng-compat-devel-0:2.3.3-3. 100% | 189.8 KiB/s |  38.1 KiB |  00m00s
                      [ 5/68] nodejs22-1:22.23.4-5.fc44.x86_6 100% | 299.6 KiB/s |  71.6 KiB |  00m00s
                      [ 6/68] catatonit-0:0.2.1-5.fc44.x86_64 100% | 815.6 KiB/s | 331.9 KiB |  00m00s
                      [ 7/68] conmon-2:2.2.1-2.fc44.x86_64    100% | 341.8 KiB/s |  56.4 KiB |  00m00s
                      [ 8/68] podman-compose-0:1.6.0-1.fc44.n 100% |  22.7 KiB/s | 184.0 KiB |  00m08s
                      [ 9/68] cmake-filesystem-0:4.3.0-1.fc44 100% |  77.3 KiB/s |  15.0 KiB |  00m00s
                      [10/68] nodejs22-libs-1:22.23.4-5.fc44. 100% |  10.0 MiB/s |  20.2 MiB |  00m02s
                      [11/68] rubygems-0:4.0.22-1.fc44.noarch 100% |   2.7 MiB/s | 457.4 KiB |  00m00s
                      [12/68] rubypick-0:1.1.1-24.fc44.noarch 100% |  51.8 KiB/s |  10.0 KiB |  00m00s
                      [13/68] python3-dotenv-0:1.2.2-1.fc44.n 100% | 326.6 KiB/s |  57.5 KiB |  00m00s
                      [14/68] ruby-libs-0:4.0.10-41.fc44.x86_ 100% |   1.3 MiB/s |   4.4 MiB |  00m04s
                      [15/68] containers-common-extra-5:0.67. 100% |  62.4 KiB/s |   9.5 KiB |  00m00s
                      [16/68] containers-common-5:0.67.2-1.fc 100% | 689.8 KiB/s | 102.1 KiB |  00m00s
                      [17/68] podman-sequoia-0:0.3.2-2.fc44.x 100% |   6.2 MiB/s |   2.4 MiB |  00m00s
                      [18/68] shadow-utils-subid-2:4.19.0-7.f 100% | 185.1 KiB/s |  30.7 KiB |  00m00s
                      [19/68] libuv-1:1.52.1-2.fc44.x86_64    100% |   1.7 MiB/s | 274.0 KiB |  00m00s
                      [20/68] nodejs22-bin-1:22.23.4-5.fc44.n 100% | 163.6 KiB/s |  30.6 KiB |  00m00s
                      [21/68] crun-0:1.30-1.fc44.x86_64       100% |   1.5 MiB/s | 285.6 KiB |  00m00s
                      [22/68] passt-0:0^20261002.gcba3570-1.f 100% |   1.5 MiB/s | 331.2 KiB |  00m00s
                      [23/68] aardvark-dns-2:1.17.1-1.fc44.x8 100% |   3.6 MiB/s | 859.3 KiB |  00m00s
                      [24/68] rubygem-psych-0:5.3.1-41.fc44.x 100% | 371.9 KiB/s |  59.5 KiB |  00m00s
                      [25/68] ruby-default-gems-0:4.0.10-41.f 100% | 268.3 KiB/s |  39.2 KiB |  00m00s
                      [26/68] passt-selinux-0:0^20261002.gcba 100% | 221.4 KiB/s |  30.8 KiB |  00m00s
                      [27/68] container-selinux-4:2.251.0-1.f 100% | 400.0 KiB/s |  58.4 KiB |  00m00s
                      [28/68] netavark-2:1.17.2-1.fc44.x86_64 100% |   1.2 MiB/s |   3.0 MiB |  00m02s
                      [29/68] rubygem-bigdecimal-0:4.0.1-41.f 100% | 501.8 KiB/s |  73.8 KiB |  00m00s
                      [30/68] nodejs22-docs-1:22.23.4-5.fc44. 100% |   9.0 MiB/s |   4.7 MiB |  00m01s
                      [31/68] ruby-bundled-gems-0:4.0.10-41.f 100% |   1.1 MiB/s | 729.1 KiB |  00m01s
                      [32/68] nodejs22-npm-bin-1:22.23.4-5.fc 100% | 183.7 KiB/s |  26.3 KiB |  00m00s
                      [33/68] nodejs22-npm-1:10.9.9-1.22.23.4 100% |   5.6 MiB/s |   2.3 MiB |  00m00s
                      [34/68] rubygem-io-console-0:0.8.2-41.f 100% | 136.7 KiB/s |  25.3 KiB |  00m00s
                      [35/68] rubygem-rdoc-0:7.0.4-41.fc44.no 100% |   2.8 MiB/s | 572.2 KiB |  00m00s
                      [36/68] rubygem-bundler-0:4.0.20-41.fc4 100% |   2.4 MiB/s | 474.2 KiB |  00m00s
                      [37/68] python3-dotenv+cli-0:1.2.2-1.fc 100% |  49.6 KiB/s |   8.7 KiB |  00m00s
                      [38/68] qemu-user-static-2:10.2.2-1.fc4 100% | 175.0 KiB/s |  28.0 KiB |  00m00s
                      [39/68] qemu-user-static-aarch64-2:10.2 100% |   4.3 MiB/s |   2.9 MiB |  00m01s
                      [40/68] qemu-user-static-alpha-2:10.2.2 100% |   3.0 MiB/s |   1.5 MiB |  00m00s
                      [41/68] qemu-user-static-arm-2:10.2.2-1 100% |   4.3 MiB/s |   2.3 MiB |  00m01s
                      [42/68] qemu-user-static-hexagon-2:10.2 100% |   3.4 MiB/s |   1.8 MiB |  00m01s
                      [43/68] qemu-user-static-hppa-2:10.2.2- 100% |   3.8 MiB/s |   1.5 MiB |  00m00s
                      [44/68] qemu-user-static-loongarch64-2: 100% |   2.7 MiB/s |   1.6 MiB |  00m01s
                      [45/68] podman-5:5.8.11-1.fc44.x86_64   100% | 827.1 KiB/s |  15.4 MiB |  00m19s
                      >>> Curl error (35): SSL connect error for https://fr2.rpmfind.net/linux/fedora/linux/updates/44/Everything/x86_64/Packages/p/podman-5.8.11-1.fc44.x86_64.rpm [TLS connect error: error:0A000126:SSL routines::unexpected eof while reading] - https://fr2.rpmfind.net/linux/fedora/linux/updates/44/Everything/x86_64/Packages/p/podman-5.8.11-1.fc44.x86_64.rpm
                      [46/68] qemu-user-static-m68k-2:10.2.2- 100% |   2.2 MiB/s |   1.5 MiB |  00m01s
                      [47/68] qemu-user-static-mips-2:10.2.2- 100% |   5.1 MiB/s |   4.1 MiB |  00m01s
                      [48/68] qemu-user-static-or1k-2:10.2.2- 100% |   4.3 MiB/s |   1.5 MiB |  00m00s
                      [49/68] qemu-user-static-ppc-2:10.2.2-1 100% |   5.2 MiB/s |   2.7 MiB |  00m01s
                      [50/68] qemu-user-static-riscv-2:10.2.2 100% |   4.5 MiB/s |   2.3 MiB |  00m00s
                      [51/68] qemu-user-static-s390x-2:10.2.2 100% |   3.7 MiB/s |   1.6 MiB |  00m00s
                      [52/68] nodejs22-full-i18n-1:22.23.4-5. 100% |   1.2 MiB/s |   8.8 MiB |  00m08s
                      [53/68] qemu-user-static-sh4-2:10.2.2-1 100% |   3.8 MiB/s |   1.8 MiB |  00m00s
                      [54/68] qemu-user-static-x86-2:10.2.2-1 100% |   4.0 MiB/s |   2.1 MiB |  00m01s
                      [55/68] qemu-user-static-xtensa-2:10.2. 100% |   4.3 MiB/s |   2.4 MiB |  00m01s
                      [56/68] composefs-0:1.0.8-5.fc44.x86_64 100% | 340.6 KiB/s |  63.4 KiB |  00m00s
                      [57/68] composefs-libs-0:1.0.8-5.fc44.x 100% | 279.5 KiB/s |  56.5 KiB |  00m00s
                      [58/68] qemu-user-static-sparc-2:10.2.2 100% |   1.1 MiB/s |   2.3 MiB |  00m02s
                      [59/68] fuse-overlayfs-0:1.17-1.fc44.x8 100% | 487.7 KiB/s |  69.2 KiB |  00m00s
                      [60/68] criu-libs-0:4.3.1-1.fc44.x86_64 100% | 244.8 KiB/s |  36.0 KiB |  00m00s
                      [61/68] criu-0:4.3.1-1.fc44.x86_64      100% |   2.4 MiB/s | 670.0 KiB |  00m00s
                      [62/68] libbsd-0:0.12.2-7.fc44.x86_64   100% | 627.9 KiB/s | 124.3 KiB |  00m00s
                      [63/68] rubygem-json-0:2.19.9-1.fc44.x8 100% | 478.2 KiB/s | 104.2 KiB |  00m00s
                      [64/68] rubygem-irb-0:1.16.0-41.fc44.no 100% | 791.8 KiB/s | 120.3 KiB |  00m00s
                      [65/68] libnet-0:1.3-7.fc44.x86_64      100% | 164.2 KiB/s |  64.0 KiB |  00m00s
                      [66/68] libmd-0:1.3.0-1.fc44.x86_64     100% | 277.0 KiB/s |  56.8 KiB |  00m00s
                      [67/68] rubygem-rbs-0:3.10.0-41.fc44.x8 100% |   1.1 MiB/s |   1.1 MiB |  00m01s
                      [68/68] qemu-user-static-microblaze-2:1 100% |  79.8 KiB/s |   1.8 MiB |  00m23s
                      --------------------------------------------------------------------------------
                      [68/68] Total                           100% |   2.8 MiB/s | 120.0 MiB |  00m43s
                      Running transaction
                      [69/69] https://keyserver.ubuntu.com/pk 100% |   1.6 KiB/s |   4.7 KiB |  00m03s
                      --------------------------------------------------------------------------------
                      [69/69] Total                           100% |   2.8 MiB/s | 120.0 MiB |  00m43s
                      Importing OpenPGP key 0x75716059:
                       UserID     : "GitHub CLI <opensource+cli@github.com>"
                       Fingerprint: 2C6106201985B60E6C7AC87323F3D4EA75716059
                       From       : https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x23F3D4EA75716059
                      The key was successfully imported.
                      Transaction failed: Signature verification failed.
                      OpenPGP check for package "gh-2.107.0-1.x86_64" (/var/cache/libdnf5/gh-cli-514f8955f024cc0d/packages/gh_2.107.0_linux_amd64.rpm) from repo "gh-cli" has failed: Import of the key didn't help, wrong key?
       Started: 10:40:26.112166
      Duration: 51887.697 ms
       Changes:   
  
  Summary for e2e-k1b-gh
  ------------
  Succeeded: 3 (changed=3)
  Failed:    1
  ------------
  Total states run:     4
  Total run time:  51.978 s
  find: _tops: No such file or directory
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-dros5k9e'}
    warnings.warn(
```

</details>

<details><summary>After: qubesctl state.apply qubes-doc.install (full Salt output)</summary>

```
e2e-k1b-gh:
  ----------
            ID: /etc/yum.repos.d/gh-cli.repo
      Function: file.managed
        Result: True
       Comment: File /etc/yum.repos.d/gh-cli.repo updated
       Started: 10:48:25.147017
      Duration: 54.391 ms
       Changes:   
                ----------
                diff:
                    New file
                mode:
                    0644
  ----------
            ID: /etc/pki/rpm-gpg/gh.asc
      Function: file.managed
        Result: True
       Comment: File /etc/pki/rpm-gpg/gh.asc updated
       Started: 10:48:25.201547
      Duration: 6.709 ms
       Changes:   
                ----------
                diff:
                    New file
                mode:
                    0644
  ----------
            ID: rpm --import /etc/pki/rpm-gpg/gh.asc
      Function: cmd.run
        Result: True
       Comment: Command "rpm --import /etc/pki/rpm-gpg/gh.asc" run
       Started: 10:48:25.211113
      Duration: 48.193 ms
       Changes:   
                ----------
                pid:
                    3014
                retcode:
                    0
                stderr:
                    warning: Certificate 23F3D4EA75716059:
                      The certificate is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
                      Subkey 23F3D4EA75716059 is expired: The primary key is not live, because Expired on 2026-09-05T12:43:48Z
                      Certificate does not have any usable signing keys
                stdout:
  ----------
            ID: qubes-doc_install
      Function: pkg.installed
        Result: False
       Comment: The following packages failed to install/update: nodejs
                6 targeted packages were installed/updated.
                The following packages were already installed: qubes-core-agent-networking, qubes-core-agent-passwordless-root, qubes-gpg-split, gnupg2, redhat-rpm-config
       Started: 10:48:27.440677
      Duration: 61249.467 ms
       Changes:   
                ----------
                aardvark-dns:
                    ----------
                    new:
                        2:1.17.1-1.fc44
                    old:
                catatonit:
                    ----------
                    new:
                        0.2.1-5.fc44
                    old:
                cmake-filesystem:
                    ----------
                    new:
                        4.3.0-1.fc44
                    old:
                composefs:
                    ----------
                    new:
                        1.0.8-5.fc44
                    old:
                composefs-libs:
                    ----------
                    new:
                        1.0.8-5.fc44
                    old:
                conmon:
                    ----------
                    new:
                        2:2.2.1-2.fc44
                    old:
                container-selinux:
                    ----------
                    new:
                        4:2.251.0-1.fc44
                    old:
                containers-common:
                    ----------
                    new:
                        5:0.67.2-1.fc44
                    old:
                containers-common-extra:
                    ----------
                    new:
                        5:0.67.2-1.fc44
                    old:
                criu:
                    ----------
                    new:
                        4.3.1-1.fc44
                    old:
                criu-libs:
                    ----------
                    new:
                        4.3.1-1.fc44
                    old:
                crun:
                    ----------
                    new:
                        1.30-1.fc44
                    old:
                fuse-overlayfs:
                    ----------
                    new:
                        1.17-1.fc44
                    old:
                gh:
                    ----------
                    new:
                        2.107.0-1
                    old:
                gpg-pubkey.(none):
                    ----------
                    new:
                        07b41f5571113294e2bed3a44baabfdb9baef944-680c1fb3,36f612dcf27f7d1a48a835e4dbfcf71c6d9f90a6-6786af3b,7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8,f3fa3f99d6281f7b3a3e5e871c3d9b627f3fada4-6616f727
                    old:
                        07b41f5571113294e2bed3a44baabfdb9baef944-680c1fb3,2c6106201985b60e6c7ac87323f3d4ea75716059-63172e8a,36f612dcf27f7d1a48a835e4dbfcf71c6d9f90a6-6786af3b,7f38bbb59d064dbcb3d84d725612b36462313325-69d4e1f8,f3fa3f99d6281f7b3a3e5e871c3d9b627f3fada4-6616f727
                libbsd:
                    ----------
                    new:
                        0.12.2-7.fc44
                    old:
                libmd:
                    ----------
                    new:
                        1.3.0-1.fc44
                    old:
                libnet:
                    ----------
                    new:
                        1.3-7.fc44
                    old:
                libuv:
                    ----------
                    new:
                        1:1.52.1-2.fc44
                    old:
                netavark:
                    ----------
                    new:
                        2:1.17.2-1.fc44
                    old:
                nodejs22:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                nodejs22-bin:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                nodejs22-docs:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                nodejs22-full-i18n:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                nodejs22-libs:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                nodejs22-npm:
                    ----------
                    new:
                        1:10.9.9-1.22.23.4.5.fc44
                    old:
                nodejs22-npm-bin:
                    ----------
                    new:
                        1:22.23.4-5.fc44
                    old:
                passt:
                    ----------
                    new:
                        0^20261002.gcba3570-1.fc44
                    old:
                passt-selinux:
                    ----------
                    new:
                        0^20261002.gcba3570-1.fc44
                    old:
                podman:
                    ----------
                    new:
                        5:5.8.11-1.fc44
                    old:
                podman-compose:
                    ----------
                    new:
                        1.6.0-1.fc44
                    old:
                podman-sequoia:
                    ----------
                    new:
                        0.3.2-2.fc44
                    old:
                python3-dotenv:
                    ----------
                    new:
                        1.2.2-1.fc44
                    old:
                python3-dotenv+cli:
                    ----------
                    new:
                        1.2.2-1.fc44
                    old:
                qemu-user-static:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-aarch64:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-alpha:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-arm:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-hexagon:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-hppa:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-loongarch64:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-m68k:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-microblaze:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-mips:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-or1k:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-ppc:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-riscv:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-s390x:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-sh4:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-sparc:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-x86:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                qemu-user-static-xtensa:
                    ----------
                    new:
                        2:10.2.2-1.fc44
                    old:
                ruby:
                    ----------
                    new:
                        4.0.10-41.fc44
                    old:
                ruby-bundled-gems:
                    ----------
                    new:
                        4.0.10-41.fc44
                    old:
                ruby-default-gems:
                    ----------
                    new:
                        4.0.10-41.fc44
                    old:
                ruby-devel:
                    ----------
                    new:
                        4.0.10-41.fc44
                    old:
                ruby-libs:
                    ----------
                    new:
                        4.0.10-41.fc44
                    old:
                rubygem-bigdecimal:
                    ----------
                    new:
                        4.0.1-41.fc44
                    old:
                rubygem-bundler:
                    ----------
                    new:
                        4.0.20-41.fc44
                    old:
                rubygem-io-console:
                    ----------
                    new:
                        0.8.2-41.fc44
                    old:
                rubygem-irb:
                    ----------
                    new:
                        1.16.0-41.fc44
                    old:
                rubygem-json:
                    ----------
                    new:
                        2.19.9-1.fc44
                    old:
                rubygem-psych:
                    ----------
                    new:
                        5.3.1-41.fc44
                    old:
                rubygem-rbs:
                    ----------
                    new:
                        3.10.0-41.fc44
                    old:
                rubygem-rdoc:
                    ----------
                    new:
                        7.0.4-41.fc44
                    old:
                rubygems:
                    ----------
                    new:
                        4.0.22-1.fc44
                    old:
                rubypick:
                    ----------
                    new:
                        1.1.1-24.fc44
                    old:
                shadow-utils-subid:
                    ----------
                    new:
                        2:4.19.0-7.fc44
                    old:
                zlib-ng-compat-devel:
                    ----------
                    new:
                        2.3.3-3.fc44
                    old:
  
  Summary for e2e-k1b-gh
  ------------
  Succeeded: 3 (changed=4)
  Failed:    1
  ------------
  Total states run:     4
  Total run time:  61.359 s
  find: _tops: No such file or directory
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib/python3.14/site-packages/salt/template.py:74: DeprecationWarning: codecs.open() is deprecated. Use open() instead.
    with codecs.open(template, encoding=SLS_ENCODING) as ifile:
  /usr/lib64/python3.14/multiprocessing/resource_tracker.py:475: UserWarning: resource_tracker: There appear to be 1 leaked semaphore objects to clean up at shutdown: {'/mp-26kp3ok_'}
    warnings.warn(
```

</details>

<details><summary>After: checks in the qube after the state</summary>

```
+ [e2e-k1b-gh] rm -f /etc/yum.repos.d/gh-cli.repo /etc/pki/rpm-gpg/gh.asc; rpm -q gh >/dev/null && rpm -e gh; for k in $(rpm -q gpg-pubkey --qf "%{NAME}-%{VERSION}-%{RELEASE} %{PACKAGER}\n" | grep -i github | cut -d" " -f1); do rpm -e $k; done; rpm -q gh; rpm -q gpg-pubkey --qf "%{VERSION} %{PACKAGER}\n" | grep -ci github
warning: erasing gpg-pubkey packages is deprecated; use rpmkeys --delete 2c6106201985b60e6c7ac87323f3d4ea75716059
package gh is not installed
0
  (rc=1)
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

Written with AI assistance.
