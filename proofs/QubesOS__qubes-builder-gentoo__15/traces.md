<details><summary>Before: stock c668a71 accepts unsigned appended SHA512 in clearsigned .DIGESTS & unkeyed GENTOO_MIRROR</summary>

```text
=== QubesOS/qubes-builder-gentoo#15 Tampered Clearsigned .DIGESTS & Unkeyed GENTOO_MIRROR A/B Proof ===
Date (UTC): 2026-12-12T12:49:49Z
Container OS: Fedora release 45 (Forty Five)
gnupg2-2.4.9-18.fc45.x86_64
curl-8.21.0-8.fc45.x86_64
wget2-wget-2.3.0-3.fc45.x86_64
gawk-5.4.1-1.fc45.x86_64
coreutils-9.11-6.fc45.x86_64
tar-1.35-10.fc45.x86_64
xz-5.8.3-2.fc45.x86_64
Stock base SHA:  c668a7141f33dcf48314ce69541f9b95260cad68
PR #15 head SHA: 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c
Real Gentoo latest-stage3-amd64-systemd.txt line 6: 20261206T170153Z/stage3-amd64-systemd-20261206T170153Z.tar.xz

============================================================
TESTING VARIANT: stock(SHA c668a7141f33dcf48314ce69541f9b95260cad68)
============================================================
[stock] Case 1 (Gentoo-signed clearsigned armor + unsigned appended SHA512): rc=0 trojan_extracted=YES_TROJAN_STAGE3_VERIFIED_AND_EXTRACTED(TROJANED_UNSIGNED_STAGE3_EXTRACTED)
  --> Verifying Gentoo gentoo stage3...
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261206T170153Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
[stock] Case 2 (GENTOO_MIRROR without +<KEY_FPR>): rc=0 binhost_added=YES_UNVERIFIED_BINHOST_WRITTEN_TO_MAKE_CONF
PORTAGE_BINHOST="https://unverified-mirror.example/gentoo/minimal"
```

</details>

<details><summary>After: PR #15 (5c2610a) rejects unsigned appended SHA512 & unkeyed GENTOO_MIRROR</summary>

```text
=== QubesOS/qubes-builder-gentoo#15 Tampered Clearsigned .DIGESTS & Unkeyed GENTOO_MIRROR A/B Proof ===
Date (UTC): 2026-12-12T12:49:49Z
Container OS: Fedora release 45 (Forty Five)
gnupg2-2.4.9-18.fc45.x86_64
curl-8.21.0-8.fc45.x86_64
wget2-wget-2.3.0-3.fc45.x86_64
gawk-5.4.1-1.fc45.x86_64
coreutils-9.11-6.fc45.x86_64
tar-1.35-10.fc45.x86_64
xz-5.8.3-2.fc45.x86_64
Stock base SHA:  c668a7141f33dcf48314ce69541f9b95260cad68
PR #15 head SHA: 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c
Real Gentoo latest-stage3-amd64-systemd.txt line 6: 20261206T170153Z/stage3-amd64-systemd-20261206T170153Z.tar.xz

============================================================
TESTING VARIANT: patched(SHA 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c)
============================================================
[patched] Case 1 (Gentoo-signed clearsigned armor + unsigned appended SHA512): rc=1 trojan_extracted=no
  --> Verifying Gentoo gentoo stage3...
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong checksum for stage3-amd64-systemd-20261206T170153Z.tar.xz
[patched] Case 2 (GENTOO_MIRROR without +<KEY_FPR>): rc=1 binhost_added=no
Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key.
=== GENTOO #15 A/B PROOF COMPLETE ===
```

</details>

<details><summary>Regression: live https://distfiles.gentoo.org stage3 + Portage GPG verify & chroot bootstrap</summary>

```text
============================================================
LIVE REGRESSION (PR #15 head): Real stage3 + portage fetch & GPG verification from https://distfiles.gentoo.org
============================================================
/w/patched/prepare-chroot-base: line 7: [: : integer expected
/w/patched/prepare-chroot-base: line 7: [: : integer expected
  --> Importing Gentoo keys...
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: key DB6B8C1F96D8BF6D: 2 signatures not checked due to missing keys
gpg: key DB6B8C1F96D8BF6D: "Gentoo ebuild repository signing key (Automated Signing Key) <infrastructure@gentoo.org>" not changed
gpg: key 9E6438C817072058: 3 signatures not checked due to missing keys
gpg: key 9E6438C817072058: "Gentoo Linux Release Engineering (Gentoo Linux Release Signing Key) <releng@gentoo.org>" not changed
gpg: key BB572E0E2D182910: 1 signature not checked due to a missing key
gpg: key BB572E0E2D182910: "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" not changed
gpg: key A13D0EF1914E7A72: 1 signature not checked due to a missing key
gpg: key A13D0EF1914E7A72: "Gentoo repository mirrors (automated git signing key) <repomirrorci@gentoo.org>" not changed
gpg: Total number processed: 4
gpg:              unchanged: 4
  --> Downloading Gentoo gentoo stage3...
  --> Verifying Gentoo gentoo stage3...
/tmp/cache-live/stage /
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: Signature made Sun Dec  6 20:01:09 2026 UTC
gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
gpg: Signature notation: manu=2,2.5+1.12,2,2
gpg: Note: This key has expired!
Primary key fingerprint: 13EB BDBE DE7A 1277 5DFD  B1BA BB57 2E0E 2D18 2910
     Subkey fingerprint: 534E 4209 AB49 EEE1 C19D  9616 2C44 695D B9F6 043D
stage3-amd64-systemd-20261206T170153Z.tar.xz: OK
/
  --> Extracting Gentoo gentoo stage3...
  --> Downloading latest Portage...
  --> Verifying latest Portage...
/tmp/cache-live/portage /
gpg: Note: Specified keyrings are ignored due to option "use-keyboxd"
gpg: Signature made Sat Dec 12 00:49:54 2026 UTC
gpg:                using RSA key E1D6ABB63BFCFB4BA02FDF1CEC590EEAC9189250
gpg: Good signature from "Gentoo ebuild repository signing key (Automated Signing Key) <infrastructure@gentoo.org>" [expired]
gpg:                 aka "Gentoo Portage Snapshot Signing Key (Automated Signing Key)" [expired]
gpg: Signature notation: manu=2,2.5+1.12,2,2
gpg: Note: This key has expired!
Primary key fingerprint: DCD0 5B71 EAB9 4199 527F  44AC DB6B 8C1F 96D8 BF6D
     Subkey fingerprint: E1D6 ABB6 3BFC FB4B A02F  DF1C EC59 0EEA C918 9250
portage-20261211.tar.bz2: OK
/
  --> Extracting latest Portage...
  --> Configuring Portage...
overlay on / type overlay (rw,relatime,lowerdir=/var/lib/containers/storage/overlay/l/5HQX3BQ2LETHU36E7GFLSBSIZC:/var/lib/containers/storage/overlay/l/CNECCIFJZPZ5RGHFBF7N5LTI7C:/var/lib/containers/storage/overlay/l/GWSKSDG24LL7DM26XKUQQ3SV4B:/var/lib/containers/storage/overlay/l/G73YPB2OW3BUMAZR7A23BZQPIC:/var/lib/containers/storage/overlay/l/TS6TFFXLW6US6FNIJOGSJT275C:/var/lib/containers/storage/overlay/l/QG2KVWZFJKWKG22GBZ3G3UDLTO:/var/lib/containers/storage/overlay/l/VRPT525FK6NVFBD6PBD5GSZGHG:/var/lib/containers/storage/overlay/l/2J4O265SQT3AFYRINZWTT5LO5H:/var/lib/containers/storage/overlay/l/4LA6Q2SMB2BUL6GKYTK4HYW2NC:/var/lib/containers/storage/overlay/l/6EDWOOSZYVAPU2FDLJXBU4T5KW:/var/lib/containers/storage/overlay/l/VES54IXJQGZRVMIC2J5GVH6ZNI,upperdir=/var/lib/containers/storage/overlay/cd6c7e48d90b3c07c0579692eb9fccf1f36009f780e8bcd2d42495252c50e9a0/diff,workdir=/var/lib/containers/storage/overlay/cd6c7e48d90b3c07c0579692eb9fccf1f36009f780e8bcd2d42495252c50e9a0/work,uuid=on,fsync=volatile,nouserxattr)
/dev/nvme0n1p1 on /w type ext4 (rw,relatime,discard,errors=remount-ro,commit=30)
proc on /proc type proc (rw,nosuid,nodev,noexec,relatime)
tmpfs on /dev type tmpfs (rw,nosuid,size=65536k,mode=755,inode64)
sysfs on /sys type sysfs (rw,nosuid,nodev,noexec,relatime)
devpts on /dev/pts type devpts (rw,nosuid,noexec,relatime,gid=5,mode=620,ptmxmode=666)
mqueue on /dev/mqueue type mqueue (rw,nosuid,nodev,noexec,relatime)
shm on /dev/shm type tmpfs (rw,nosuid,nodev,noexec,relatime,size=64000k,inode64)
tmpfs on /run/.containerenv type tmpfs (rw,size=12954304k,nr_inodes=819200,mode=755,inode64)
tmpfs on /etc/hostname type tmpfs (rw,size=12954304k,nr_inodes=819200,mode=755,inode64)
tmpfs on /etc/resolv.conf type tmpfs (rw,size=12954304k,nr_inodes=819200,mode=755,inode64)
tmpfs on /etc/hosts type tmpfs (rw,size=12954304k,nr_inodes=819200,mode=755,inode64)
cgroup2 on /sys/fs/cgroup type cgroup2 (rw,nosuid,nodev,noexec,relatime,nsdelegate,memory_recursiveprot)
tmpfs on /tmp/inst-stock-2/dev type tmpfs (rw,nosuid,size=65536k,mode=755,inode64)
devpts on /tmp/inst-stock-2/dev/pts type devpts (rw,nosuid,noexec,relatime,gid=5,mode=620,ptmxmode=666)
mqueue on /tmp/inst-stock-2/dev/mqueue type mqueue (rw,nosuid,nodev,noexec,relatime)
shm on /tmp/inst-stock-2/dev/shm type tmpfs (rw,nosuid,nodev,noexec,relatime,size=64000k,inode64)
proc on /tmp/inst-stock-2/proc type proc (rw,relatime)
sysfs on /tmp/inst-stock-2/sys type sysfs (rw,nosuid,nodev,noexec,relatime)
tmpfs on /tmp/inst-patched-2/dev type tmpfs (rw,nosuid,size=65536k,mode=755,inode64)
devpts on /tmp/inst-patched-2/dev/pts type devpts (rw,nosuid,noexec,relatime,gid=5,mode=620,ptmxmode=666)
mqueue on /tmp/inst-patched-2/dev/mqueue type mqueue (rw,nosuid,nodev,noexec,relatime)
shm on /tmp/inst-patched-2/dev/shm type tmpfs (rw,nosuid,nodev,noexec,relatime,size=64000k,inode64)
proc on /tmp/inst-patched-2/proc type proc (rw,relatime)
sysfs on /tmp/inst-patched-2/sys type sysfs (rw,nosuid,nodev,noexec,relatime)
tmpfs on /tmp/inst-live/dev type tmpfs (rw,nosuid,size=65536k,mode=755,inode64)
devpts on /tmp/inst-live/dev/pts type devpts (rw,nosuid,noexec,relatime,gid=5,mode=620,ptmxmode=666)
mqueue on /tmp/inst-live/dev/mqueue type mqueue (rw,nosuid,nodev,noexec,relatime)

[... emerge-webrsync + emerge --oneshot freetype harfbuzz build output omitted here; see full e2e-prepare-chroot-base.log ...]

 * Use eselect news read to view new items.

Verified & extracted Gentoo stage3 rootfs contents:
-rw-r--r--  1 root root   32 Apr  5  2026 /tmp/inst-live/etc/gentoo-release

/tmp/inst-live/:
total 56
drwxr-xr-x  16 root root  4096 Dec  6 19:42 .
drwxrwxrwt   1 root root  4096 Dec 12 11:32 ..
lrwxrwxrwx   1 root root     7 Dec  6 19:42 bin -> usr/bin
drwxr-xr-x   2 root root  4096 Dec  6 19:42 boot
drwxr-xr-x  12 root root 10140 Dec 12 11:32 dev
drwxr-xr-x  38 root root  4096 Dec 12 12:43 etc
drwxr-xr-x   2 root root  4096 Dec  6 19:42 home
lrwxrwxrwx   1 root root     7 Dec  6 19:42 lib -> usr/lib
lrwxrwxrwx   1 root root     9 Dec  6 19:42 lib64 -> usr/lib64
drwxr-xr-x   2 root root  4096 Dec  6 19:42 media
drwxr-xr-x   2 root root  4096 Dec  6 19:42 mnt
drwxr-xr-x   2 root root  4096 Dec  6 19:42 opt
dr-xr-xr-x 975 root root     0 Dec 12 11:32 proc
drwx------   2 root root  4096 Dec  6 19:43 root
drwxr-xr-x   3 root root  4096 Dec 12 12:41 run
lrwxrwxrwx   1 root root     7 Dec  6 19:42 sbin -> usr/bin
dr-xr-xr-x  13 root root     0 Dec 12 11:32 sys
drwxrwxrwt   2 root root  4096 Dec 12 12:43 tmp
drwxr-xr-x  12 root root  4096 Dec 12 11:32 usr
drwxr-xr-x   9 root root  4096 Dec  6 19:50 var
Gentoo Base System release 2.18
```

</details>
