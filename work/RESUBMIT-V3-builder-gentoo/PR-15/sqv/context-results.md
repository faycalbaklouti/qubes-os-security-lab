# Results for the patch rounds (all runs on aws2-free paths shown as /home/user/gentoo-test)

Images: stock = qubes-builderv2 a2cc57b dockerfiles/fedora.Dockerfile; patched = the same with sequoia-sqv (commit 241bb76, tree c73edfb). #15 trees: main e359da7, commit 1 0aada69, final 0178146, fix reverted e359da7.

## Arms (local web server as distfiles.gentoo.org unless live; stub chroot stops each run after the Portage step)

### arm-A1-main-forged-digests
```
### tree: main (c668a71 Several updates, tree e359da7)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: existing (/root/.gnupg)
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
gpg: Note: This key has expired!
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
### exit code: 1
### install dir: MODIFIED present
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A2-final-forged-digests
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A3-final-no-asc
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
### exit code: 8
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A4-final-digests-as-asc
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A5-final-name-dash-help
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
           Message has been manipulated
    --> Wrong signature for --help
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A6-reverted-forged-digests
```
### tree: fix-reverted (0c92545 Revert "keys: update the Gentoo release keys", tree e359da7)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: existing (/root/.gnupg)
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
gpg: Note: This key has expired!
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
### exit code: 1
### install dir: MODIFIED present
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-A7-final-image-without-sqv
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:a2cc57b-stock
### sqv: /home/user/gentoo-test/e2e2/scripts/run-arm.sh: line 18: sqv: command not found
### root GnuPG home before the build: fresh (none)
/home/user/gentoo-test/e2e2/trees/final/scripts/../prepare-chroot-base: line 49: sqv: command not found
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-C1-commit1-real-files
```
### tree: c1 (64769af keys: update the Gentoo release keys, tree 0aada69)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: existing (/root/.gnupg)
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [unknown]
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
gpg: Good signature from "Gentoo ebuild repository signing key (Automated Signing Key) <email>" [unknown]
portage-20261215.tar.bz2: OK
### harness: stub chroot called (/tmp/run/install env -i /bin/bash -l -c env-update), the run stops here
### exit code: 97
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest present
### install dir: etc/.extracted_portage present
```

### arm-F1-main-new-container
```
### tree: main (c668a71 Several updates, tree e359da7)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
gpg: Can't check signature: No public key
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-L1-final-live-distfiles
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
### exit code: 8
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-L2-final-live-mirror
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
### exit code: 8
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-R1-main-real-files
```
### tree: main (c668a71 Several updates, tree e359da7)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: existing (/root/.gnupg)
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>" [expired]
gpg: Note: This key has expired!
stage3-amd64-systemd-20261213T170451Z.tar.xz: OK
gpg: Good signature from "Gentoo ebuild repository signing key (Automated Signing Key) <email>" [expired]
gpg: Note: This key has expired!
portage-20261215.tar.bz2: OK
### harness: stub chroot called (/tmp/run/install env -i /bin/bash -l -c env-update), the run stops here
### exit code: 97
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest present
### install dir: etc/.extracted_portage present
```

### arm-R2-final-real-files
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
portage-20261215.tar.bz2: OK
### harness: stub chroot called (/tmp/run/install env -i /bin/bash -l -c env-update), the run stops here
### exit code: 97
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest present
### install dir: etc/.extracted_portage present
```

### arm-R3-final-old-key-file
```
### tree: final-oldkeys (4005e63 TEST ONLY: the 2020 key file under the new name, tree c3de2cf)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
           The primary key is not live
  because: Expired on 2022-01-01T12:00:02Z
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-T1-final-tampered-stage3
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
           Message has been manipulated
    --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release absent
### install dir: etc/.extracted_stage3 absent
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-T2-final-tampered-portage
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
           Message has been manipulated
    --> Wrong signature for portage-20261215.tar.bz2
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

### arm-T3-final-wrong-portage-signature
```
### tree: final (ed999b0 prepare-chroot-base: verify stage3 and Portage with sqv, tree 0178146)
### image: localhost/qb-fedora-sqvtest:5cfbced-sqv
### root GnuPG home before the build: fresh (none)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
           Message has been manipulated
    --> Wrong signature for portage-20261215.tar.bz2
### exit code: 1
### install dir: MODIFIED absent
### install dir: etc/gentoo-release present
### install dir: etc/.extracted_stage3 present
### install dir: usr/portage/Manifest absent
### install dir: etc/.extracted_portage absent
```

## qb -t gentoo-minimal template prep (podman executor, patched image plus a test-only sudo layer; test-only listing commit on both trees)

### main-listing
```
### qb template prep, tree: main-listing (9323037 TEST ONLY: parse the current Portage snapshot listing, tree 3ba7831)
### builderv2: 5cfbced Install 'sequoia-sqv' in build container
### executor image: localhost/qb-fedora-sqvtest:5cfbced-sqv-sudofix
### qb exited by itself, qb exit code: 1, 10 s
### detaching loop device left by prepare-image: /dev/loop0
01:18:01 [qb.template.gentoo-minimal.prep]   --> Verifying Gentoo gentoo stage3...
01:18:01 [qb.template.gentoo-minimal.prep] gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
01:18:01 [qb.template.gentoo-minimal.prep] gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
01:18:01 [qb.template.gentoo-minimal.prep] gpg: Can't check signature: No public key
01:18:01 [qb.template.gentoo-minimal.prep]     --> Wrong signature for stage3-amd64-systemd-20261213T170451Z.tar.xz
```

### final-listing
```
### qb template prep, tree: final-listing (e7f1e78 TEST ONLY: parse the current Portage snapshot listing, tree f8102e0)
### builderv2: 5cfbced Install 'sequoia-sqv' in build container
### executor image: localhost/qb-fedora-sqvtest:5cfbced-sqv-sudofix
### stopped by this script at the first package build (>>> Emerging), qb exit code: 137, 95 s
### removing executor container 0394c36b716d
### detaching loop device left by prepare-image: /dev/loop0
01:18:11 [qb.template.gentoo-minimal.prep]   --> Verifying Gentoo gentoo stage3...
01:18:11 [qb.template.gentoo-minimal.prep] 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
01:18:11 [qb.template.gentoo-minimal.prep]   --> Extracting Gentoo gentoo stage3...
01:18:16 [qb.template.gentoo-minimal.prep]   --> Verifying latest Portage...
01:18:16 [qb.template.gentoo-minimal.prep] DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
01:18:16 [qb.template.gentoo-minimal.prep] portage-20261216.tar.bz2: OK
01:18:16 [qb.template.gentoo-minimal.prep]   --> Extracting latest Portage...
01:19:19 [qb.template.gentoo-minimal.prep] Calculating dependencies ... done!
01:19:19 [qb.template.gentoo-minimal.prep] >>> Verifying ebuild manifests
01:19:22 [qb.template.gentoo-minimal.prep] >>> Emerging (1 of 31) media-fonts/liberation-fonts-2.1.5::gentoo
```

## Images, mock image, Qubes executor list, Qubes disposable
```
276'
build-stock.log:### date: 2026-12-17T01:04:26Z
build-stock.log:### podman version 4.9.3
build-stock.log:### podman build exit code: 0
build-stock.log:### packages in the image: package sequoia-sqv is not installed gnupg2-2.4.9-2.fc42.x86_64 
build-stock.log:### sqv in the image: 
build-sqv.log:### builderv2: 5cfbced06ff921732ac53f785b17634107cf237d Install 'sequoia-sqv' in build container
build-sqv.log:### date: 2026-12-17T01:04:27Z
build-sqv.log:### podman version 4.9.3
build-sqv.log:### podman build exit code: 0
build-sqv.log:### packages in the image: sequoia-sqv-1.3.0-6.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64 
sqv sqv 1.3.0 (sequoia-openpgp 2.3.0, using OpenSSL 3.2.6 30 Sep 2025) 
### builderv2: 5cfbced06ff921732ac53f785b17634107cf237d Install 'sequoia-sqv' in build container
### date: 2026-12-17T01:13:34Z
### mock init done
### podman build exit code: 0
### packages in the image: sequoia-sqv-1.3.0-6.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64 fedora-release-common-42-31.noarch 
### sqv on Gentoo's real Portage snapshot signature with the new key file
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
### rc=0
### date: 2026-12-17T01:15:33Z
### list: 5cfbced Install 'sequoia-sqv' in build container dependencies-fedora-qubes-executor.txt, 35 packages
Fedora release 43 (Forty Three)
### dnf install --assumeno of the whole list
dnf exit code: 1 (1 is expected: --assumeno stops before the install)
Installing:
 sequoia-sqv x86_64 1.5.0-1.fc43 updates 2.7 MiB
Transaction Summary:
 Installing: 696 packages
Operation aborted by the user.
package lines in the transaction: 698
### sqv from the list
sequoia-sqv-1.5.0-1.fc43.x86_64
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
rc=0
### disposable template: default-dvm, template fedora-44-xfce, net qube ''
### date: 2026-12-17T01:18:23Z
### Fedora release 44 (Forty Four), qube disp-test, Qubes agent qubes-core-agent-4.3.48-1.fc44.x86_64
### install exit code: 0
sequoia-sqv-1.5.0-3.fc44.x86_64
sqv 1.5.0 (sequoia-openpgp 2.5.0, using OpenSSL 3.5.9)
### real Portage snapshot signature
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
rc=0
flipped byte 30000000
### the same signature over the copy with one byte changed
Verifying signature:
           Message has been manipulated
rc=1
### qvm-run exit code: 0
### qubes left over: (none if empty)
dom0 payload removed
```

## ShellCheck (shellcheck -e SC1117 prepare-chroot-base): main 9 findings, commit 1 9, commit 2 6 (3 fewer SC2086, no new kind)
# Round 2 (patch, QubesOS/qubes-builder-gentoo#15): responses

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), 3 blocking and 7 non-blocking points. Author of the patch and of these answers: Claude Opus 5.5. The trees didn't change in this round, only the two commit messages. Commit 1 is now `64769af` (tree `0aada69`), commit 2 `ed999b0` (tree `0178146`). `git diff --shortstat main` is the same before and after: 3 files changed, 317 insertions(+), 432 deletions(-). The script part is 4 insertions and 11 deletions; the rest is the key file.

## Blocking

1. The verifier claim exceeds the evidence. Fixed in commit 2's message: "Unlike gpg, sqv rejects signatures from the expired key copies and, with Fedora's default policy, DSA-1024 signatures." Evidence: arm R3 (`sqv` with the 2020 file: "The primary key is not live, because: Expired on 2022-01-01") against arm R1 (`gpg` with the same file: "Good signature ... [expired]", exit 0), and `dsa1024-probe.log` (`sqv` exits 1, `gpg` exits 0).
2. The key provenance sentence names the wrong object. Fixed in commit 1's message: "unpacked from the distfile gentoo-release.asc.20260125.gz, whose SHA512 matches the Manifest in the Gentoo repository." The sha256 of the unpacked file is on the proof page (`keys-provenance.log`).
3. No end-to-end results. Done, and given to round 3 as context. Arms A1 to A7, T1 to T3, F1, R1 to R3, C1, L1 and L2 ran in the Fedora 42 executor image built from the patched qubes-builderv2, and `qb -t gentoo-minimal template prep` ran on `main` and on the final tree. The ShellCheck comparison is 9 findings on `main`, 9 on commit 1 and 6 on commit 2, with no new kind. The listing workaround is a separate test-only commit, used only by the two `qb` runs and absent from the branch (`git log main..HEAD` lists the two commits). The companion dependency goes into the PR body as `Requires: <builderv2 PR>`.

## Non-blocking

1. Attacker by role. Fixed: "A network attacker could make a Gentoo template build extract a stage3 tarball of their own as root."
2. Mechanism without an actor. Fixed: "The script verified the signature of the clearsigned .DIGESTS file, but took SHA512 lines from the whole file, so it accepted a hash line appended after the signed part."
3. GnuPG directory against the account's home. Fixed: "It also needs no GnuPG directory: in a new Fedora builder container, GnuPG 2.4 turns on keyboxd for root and then ignores the keyring option." Arm F1 shows it: "Specified keyrings are ignored due to option use-keyboxd", then "No public key".
4. Keep the detached check, messages, quoting and `--`. Agreed, no change.
5. One `GENTOO_KEYRING` assignment, no `readlink`, no helper. Agreed, no change.
6. Binhost, mirror protocol and listing stay out. Agreed, no change. The GnuPG settings stay for the binhost.
7. Two commits. Agreed. Both messages pass the checker with 0 failures and 0 warnings after this round's edits.
