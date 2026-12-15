Someone on the network path can make `prepare-chroot-base` accept and extract (as root) a stage3 tarball of their choice. The stage3 is fetched over plain `http://`, and after `gpg --verify` the script reads hashes from the raw `.DIGESTS` file, so unsigned lines appended after the signature are trusted.

Stock awk takes every `SHA512 HASH` line, so the attacker serves a genuine Gentoo-signed file that has no SHA512 section of its own and appends one for their tarball. `gpg --verify` passes on the signed part, and `sha512sum -c` passes on the appended line.

This PR:

- fetches from `https://distfiles.gentoo.org` by default (`Makefile.gentoo` and the script), and the Portage snapshot listing now uses `GENTOO_DISTFILES` instead of a hardcoded `http://` URL;
- reads hashes only from `gpg --output ... --decrypt` output, takes the single SHA512 line for `$STAGE_FILE` from the `# SHA512 HASH` section, and checks it with `sha512sum --strict`;
- refuses `GENTOO_MIRROR` without a `+<KEY_FPR>` suffix. This changes behaviour: an unkeyed mirror used to be added as an unverified `PORTAGE_BINHOST` and now stops the build;
- makes the Portage snapshot match non-greedy (`portage-[^"]*\.tar\.bz2`). The current listing has `title="..."` attributes, so the old pattern picks a broken file name:

```console
$ curl -sL https://distfiles.gentoo.org/snapshots/ | grep -o 'portage.*.tar.bz2">' | sed 's/">//g; $d' | tail -1
portage-20261211.tar.bz2" title="portage-20261211.tar.bz2
$ curl -sL https://distfiles.gentoo.org/snapshots/ | grep -o 'portage-[^"]*\.tar\.bz2">' | sed 's/">//g; $d' | tail -1
portage-20261211.tar.bz2
```

| `prepare-chroot-base` case | Stock `c668a71` | This PR `5c2610a` |
|---|---|---|
| Gentoo-signed file + unsigned `# SHA512 HASH` appended after `-----END PGP SIGNATURE-----` | `stage3-amd64-systemd-20261206T170153Z.tar.xz: OK`, trojaned stage3 extracted, `rc=0` | `Wrong checksum for stage3-amd64-systemd-20261206T170153Z.tar.xz`, nothing extracted, `rc=1` |
| `GENTOO_MIRROR` without `+<KEY_FPR>` | `PORTAGE_BINHOST="https://unverified-mirror.example/gentoo/minimal"` written, `rc=0` | `Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key.`, `rc=1` |
| Live `https://distfiles.gentoo.org` | not run (snapshot name broken, see above) | stage3 and `portage-20261211.tar.bz2` verified, `emerge-webrsync` and `emerge --oneshot freetype harfbuzz` ran, `Gentoo Base System release 2.18` |

Fixes QubesOS/qubes-issues#11386

Tested in the `qubesos-ci:latest` container (Fedora 45, `gnupg2-2.4.9-18.fc45`, `wget2-wget-2.3.0-3.fc45`) by running `prepare-chroot-base` directly on stock (`c668a71`) and on this PR (`5c2610a`). Not tested: a run through `make template`, the rest of the template build (`02_install_groups.sh`, `04_install_qubes.sh`), and any run on a Qubes OS system. The build log starts with an earlier A/B attempt where stock and patched both stopped at harness setup errors (`rc=8`/`rc=32`, missing mount points). That attempt isn't counted here, and the A/B was rerun (the trace below).

Two lines in the traces aren't caused by this PR. `line 7: [: : integer expected` appears because the script was run without `VERBOSE`/`DEBUG`, which qubes-builder normally sets. gpg marks the shipped Gentoo keys `[expired]` on stock and with this PR alike.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/README.md

<details><summary>Before and after: tampered .DIGESTS and unkeyed GENTOO_MIRROR (one run, verbatim)</summary>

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
TESTING VARIANT: stock (SHA c668a7141f33dcf48314ce69541f9b95260cad68)
============================================================
[stock] Case 1 (Gentoo-signed clearsigned armor + unsigned appended SHA512): rc=0 trojan_extracted=YES_TROJAN_STAGE3_VERIFIED_AND_EXTRACTED(TROJANED_UNSIGNED_STAGE3_EXTRACTED)
  --> Verifying Gentoo gentoo stage3...
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
stage3-amd64-systemd-20261206T170153Z.tar.xz: OK
  --> Extracting Gentoo gentoo stage3...
[stock] Case 2 (GENTOO_MIRROR without +<KEY_FPR>): rc=0 binhost_added=YES_UNVERIFIED_BINHOST_WRITTEN_TO_MAKE_CONF
PORTAGE_BINHOST="https://unverified-mirror.example/gentoo/minimal"

============================================================
TESTING VARIANT: patched (SHA 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c)
============================================================
[patched] Case 1 (Gentoo-signed clearsigned armor + unsigned appended SHA512): rc=1 trojan_extracted=no
  --> Verifying Gentoo gentoo stage3...
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
    --> Wrong checksum for stage3-amd64-systemd-20261206T170153Z.tar.xz
[patched] Case 2 (GENTOO_MIRROR without +<KEY_FPR>): rc=1 binhost_added=no
Refusing GENTOO_MIRROR without +<GPG_KEY_FINGERPRINT> verification key.
=== GENTOO #15 A/B PROOF COMPLETE ===
```

Full file: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/e2e-ab-tampered-digests.log

</details>

<details><summary>Regression: live https://distfiles.gentoo.org stage3 + Portage verify and chroot bootstrap with this PR</summary>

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

[... container mount table omitted here; see full trace-regression-live-gentoo.log ...]

[... emerge-webrsync + emerge --oneshot freetype harfbuzz build output omitted here; see full e2e-prepare-chroot-base.log ...]

 * Use eselect news read to view new items.

Verified & extracted Gentoo stage3 rootfs contents:
-rw-r--r--  1 root root   32 Apr  5  2026 /tmp/inst-live/etc/gentoo-release

[... ls -la of /tmp/inst-live/ omitted here; see full trace-regression-live-gentoo.log ...]
Gentoo Base System release 2.18
```

Full files: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/trace-regression-live-gentoo.log and https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e1343c18943b0476b7109d33bb52690b2bb4d73d/proofs/QubesOS__qubes-builder-gentoo__15/e2e-prepare-chroot-base.log

</details>

Written with AI assistance.
