# Context for the patch rounds

## Executor image build logs (decisive lines)
```
### builderv2: a2cc57b26d265c51df23a500dfe864b2065951ec Merge remote-tracking branch 'origin/pr/276'
### date: 2026-12-17T01:04:26Z
### podman version 4.9.3
### podman build exit code: 0
### packages in the image: package sequoia-sqv is not installed gnupg2-2.4.9-2.fc42.x86_64 
### sqv in the image: 

### builderv2: 5cfbced06ff921732ac53f785b17634107cf237d Install 'sequoia-sqv' in build container
### date: 2026-12-17T01:04:27Z
### podman version 4.9.3
### podman build exit code: 0
### packages in the image: sequoia-sqv-1.3.0-6.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64 
### sqv in the image: /usr/sbin/sqv sqv 1.3.0 (sequoia-openpgp 2.3.0, using OpenSSL 3.2.6 30 Sep 2025) 
```

## sqv probes in the Fedora 42 image
```
### sequoia-sqv-1.3.0-6.fc42.x86_64 crypto-policies-20251125-1.git3839d0e.fc42.noarch 
### system crypto policy: DEFAULT
### sequoia back-end: lrwxrwxrwx 1 root root 46 Aug  3  2025 /etc/crypto-policies/back-ends/sequoia.config -> /usr/share/crypto-policies/DEFAULT/sequoia.txt
1:[hash_algorithms]
5:sha1.collision_resistance = "never"
6:sha1.second_preimage_resistance = "never"
23:[symmetric_algorithms]
37:[asymmetric_algorithms]
38:ignore_invalid = [ "x25519", "x448", "mlkem768-x25519", "mlkem1024-x448", "ed25519", "ed448", "eddsa", "mldsa65-ed25519", "mldsa87-ed448" ]
43:dsa1024 = "never"
44:dsa2048 = "never"
45:dsa3072 = "never"
46:dsa4096 = "never"
56:eddsa = "always"
58:mldsa65-ed25519 = "never"
59:mldsa87-ed448 = "never"
68:[aead_algorithms]
### 1. real stage3 signature, new key file, with --
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
rc=0
### 2. a file named --help after --
Error: Reading "--help": No such file or directory (os error 2)

Caused by:
    No such file or directory (os error 2)
rc=1
### 3. DSA-1024 key made here, SHA-512 detached signature
gpg: directory '/tmp/tmp.Nu8ZhC9kjx/openpgp-revocs.d' created
gpg: revocation certificate stored as '/tmp/tmp.Nu8ZhC9kjx/openpgp-revocs.d/BDF5AFEBFE6EA5C551859CE6BCD55161316908F5.rev'
:signature packet: algo 17, keyid BCD55161316908F5
	digest algo 10, begin of digest 62 6c
Signing key on BDF5AFEBFE6EA5C551859CE6BCD55161316908F5 is not bound:
           No binding signature at time 2026-12-17T01:00:28Z
  because: Policy rejected non-revocation signature (PositiveCertification) requiring second pre-image resistance
  because: SHA1 is not considered secure
rc=1
### 4. the same signature checked with gpg --verify
gpg: depth: 0  valid:   1  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 1u
gpg: Good signature from "dsa1024 probe <probe@example.invalid>" [ultimate]
rc=0
### 5. hash algorithms of the self-signatures in keys/9FA64B92F95E706BF28E2CA6484010B5CDC576E2.asc
      1 digest algo 2, begin of digest 3c b9
      1 digest algo 2, begin of digest 95 29
      1 version 4, created 1545907057, md5len 0, sigclass 0x13
      1 version 4, created 1545907057, md5len 0, sigclass 0x18

### sequoia-sqv-1.3.0-6.fc42.x86_64 sequoia-sq-1.3.1-11.fc42.x86_64 gnupg2-2.4.9-2.fc42.x86_64 
### hash and key algorithms in the probe key and signature (2 = SHA1, 10 = SHA512, 17 = DSA)
:public key packet:
pkey[0]: [1024 bits]
version 4, created 1797469287, md5len 0, sigclass 0x13
digest algo 10, begin of digest 98 ce
:signature packet: algo 17, keyid 8E54EB2C2D528391
digest algo 10, begin of digest 29 80
### sqv on the probe signature
Signing key on 29806845A2234CB2B2EE4A5B8E54EB2C2D528391 is not bound:
           Policy rejected asymmetric algorithm
  because: DSA1024 is not considered secure
rc=1
### gpg --verify on the same signature
gpg: Good signature from "dsa1024 probe <probe@example.invalid>" [ultimate]
rc=0
### sq inspect of Gentoo's key file: each certificate under this policy
OpenPGP Certificate.
      Fingerprint: EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 10years 1month 3days 12h 21m 7s)
        Key flags: certification
           Subkey: F748E9B3C47E393CC24C8FAF7C2AC09CD98F2EDF
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 10years 1month 3days 12h 19m 5s)
        Key flags: signing
OpenPGP Certificate.
      Fingerprint: DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 16years 7months 5days 17h 3m 51s)
        Key flags: certification
           Subkey: E1D6ABB63BFCFB4BA02FDF1CEC590EEAC9189250
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 16years 7months 5days 17h 3m 18s)
        Key flags: signing
OpenPGP Certificate.
      Fingerprint: D99EAC7379A850BCE47DA5F29E6438C817072058
                   Invalid: Policy rejected asymmetric algorithm: DSA1024 is not considered secure
  Public-key algo: DSA
           Subkey: C7FAC844D6122F080E1821A10403710E1415B4ED
                   Invalid: primary key: Policy rejected asymmetric algorithm, because DSA1024 is not considered secure
  Public-key algo: ElGamal
OpenPGP Certificate.
      Fingerprint: 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 18years 10months 5days 4h 39m 36s)
        Key flags: certification, signing
           Subkey: 534E4209AB49EEE1C19D96162C44695DB9F6043D
  Public-key algo: RSA
  Expiration time: 2028-07-01 00:00:00 UTC (creation time + 9years 4months 6days 11h 47m 26s)
        Key flags: signing
```

## Key provenance
```
### date: 2026-12-17T00:51:15Z
### Manifest line (sec-keys/openpgp-keys-gentoo-release, Gentoo repository snapshot of Tue, 15 Dec 2026 00:45:00 +0000)
DIST gentoo-release.asc.20260125.gz 14059 BLAKE2B 461167bbd4188c38e78e8d4e220d4da4f0b81b87064da7805c06c75402b629a03b3cdadd5fb2001d6db970e426ee420de655da160ae1399f916ba814a35ce7db SHA512 12cb97e0c0d613d75f36e3543eb8ed566f5ab66895ca7b4abcf3d60adae23ac6230b905972f0ca668187755cef2aaae68b6b01d6372796a8ee566957e36cd3e5
### https://distfiles.gentoo.org/distfiles/37/gentoo-release.asc.20260125.gz: SHA512 matches the Manifest
### https://dev.gentoo.org/~sam/dist/sec-keys/openpgp-keys-gentoo-release/gentoo-release.asc.20260125.gz: SHA512 matches the Manifest
### sha256 of the unpacked file: 47a5e5a7bc0a983c247a7eddf000f1449ae30d11f517f9aaa8c54d25268c7b1e
### keys in the file (gpg --show-keys)
pub   rsa4096 2018-05-28 [C] [expires: 2028-07-01]
      EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72
uid                      Gentoo repository mirrors (automated git signing key) <email>
sub   rsa2048 2018-05-28 [S] [expires: 2028-07-01]
      F748E9B3C47E393CC24C8FAF7C2AC09CD98F2EDF

pub   rsa4096 2011-11-25 [C] [expires: 2028-07-01]
      DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D
uid                      Gentoo ebuild repository signing key (Automated Signing Key) <email>
uid                      Gentoo Portage Snapshot Signing Key (Automated Signing Key)
sub   rsa4096 2011-11-25 [S] [expires: 2028-07-01]
      E1D6ABB63BFCFB4BA02FDF1CEC590EEAC9189250

pub   dsa1024 2004-07-20 [SC] [expires: 2028-07-01]
      D99EAC7379A850BCE47DA5F29E6438C817072058
uid                      Gentoo Linux Release Engineering (Gentoo Linux Release Signing Key) <email>
sub   elg2048 2004-07-20 [E] [expires: 2028-07-01]
      C7FAC844D6122F080E1821A10403710E1415B4ED

pub   rsa4096 2009-08-25 [SC] [expires: 2028-07-01]
      13EBBDBEDE7A12775DFDB1BABB572E0E2D182910
uid                      Gentoo Linux Release Engineering (Automated Weekly Release Key) <email>
sub   rsa2048 2019-02-23 [S] [expires: 2028-07-01]
      534E4209AB49EEE1C19D96162C44695DB9F6043D

### Gentoo's list at https://www.gentoo.org/downloads/signatures/ (fingerprint | package | description | created | expiry)
13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 | sec-keys/openpgp-keys-gentoo-release | Gentoo Linux Release Engineering (Automated Weekly Release Key) | 2009-08-25 | 2028-07-01
DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D | sec-keys/openpgp-keys-gentoo-release | Gentoo ebuild repository signing key (Automated Signing Key) | 2011-11-25 | 2028-07-01
EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72 | sec-keys/openpgp-keys-gentoo-release | Gentoo repository mirrors (GitHub) (automated git signing key) | 2018-05-28 | 2028-07-01
D99EAC7379A850BCE47DA5F29E6438C817072058 | sec-keys/openpgp-keys-gentoo-release | Gentoo Linux Release Engineering (Gentoo Linux Release Signing Key) | 2004-07-20 | 2027-06-01
### the same keys on keyserver.ubuntu.com, fetched by fingerprint
keyserver: 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 2028-07-01 | file: 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 2028-07-01
keyserver: DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D 2028-07-01 | file: DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D 2028-07-01
keyserver: EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72 2028-07-01 | file: EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72 2028-07-01
keyserver: D99EAC7379A850BCE47DA5F29E6438C817072058 2028-07-01 | file: D99EAC7379A850BCE47DA5F29E6438C817072058 2028-07-01
```

## Plan and the plan round's responses
# Plan: #15 to `sqv`, and `sequoia-sqv` in the qubes-builderv2 images

Problem. QubesOS/qubes-builder-gentoo#15 (open, head `b5756ab`, `[sec:low]`) verifies the stage3 tarball against Gentoo's detached signature with `gpg`. That `gpg` accepts the expired 2020 copies of Gentoo's keys in `keys/` (it prints a note and exits 0), and in a new qubes-builderv2 Fedora container `gpg` 2.4 uses keyboxd, ignores `--keyring` and refuses every stage3. DemiMarie asked "Should Sequoia be used instead?" (14 Dec). We answered that the switch needs current keys in `keys/` and `sequoia-sqv` in the builderv2 executor images. She replied "`sequoia-sqv` in the images is a good idea." (17 Dec 00:15 UTC).

Facts the options rest on:
- builderv2 `main` `a2cc57b`: `sqv` is in the host lists (`dependencies-fedora.txt`, `dependencies-debian.txt`) and `fetch/scripts/verify-file` prefers it. It is in no executor image: not in `dockerfiles/{fedora,fedora-mock,debian,ubuntu}.Dockerfile`, not in `dependencies-fedora-qubes-executor.txt` (read by the ansible roles `builder-executor-template` and `builder-qube-template`). `example-configs/gentoo.yml` builds in `qubes-builder-fedora:latest`, and GitLab `QubesOS/docker-images` builds that image from `dockerfiles/fedora.Dockerfile`.
- No duplicate: GitHub search for `sqv` and `sequoia` in builderv2 finds only closed fetch PRs (#97, #103, #107, #165, #230); open PRs #209, #218 and #271 touch other files. Nothing in our submissions or the judge queue.
- `keys/gentoo-release.asc.20200704` is version 20200704 of Gentoo's `sec-keys/openpgp-keys-gentoo-release` file (fepitre's `4ca299e`, "Use keys provided by ...openpgp-keys-gentoo-release"). Its four keys expired in 2020 and 2022. The current version is 20260125: same four keys, expiry 2028-07-01, and its hash matches the Gentoo repository Manifest from distfiles.gentoo.org and dev.gentoo.org.
- Proof of 14 Dec: `sqv` 1.3.0 in the Fedora 42 image rejects both Gentoo signatures with the shipped file and accepts them with current keys.

## Part 1: qubes-builderv2 PR
- A1. Add `sequoia-sqv` to `fedora.Dockerfile`, `fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt`, one line each, one commit. Precedent: marmarek `3691fd8` "Install 'hostname' in build container" ("pbuilder needs it.") touched exactly these three files. fepitre `3da126c` keeps the executor list in step with the Dockerfile.
- A2. A1 plus `sqv` in the Debian and Ubuntu images. Not needed: Gentoo templates build in the Fedora image, so this would be a change beyond the bug.
- A3. Install `sqv` from builder-gentoo or the template plugin at build time. No: a distribution special case in a generic plugin (#233), and network installs during a build.
- Choice: A1. Title and tag: `Install 'sequoia-sqv' in build container [sec:low]`, the tag of the fix it serves (one issue, its fix PRs share the tag). The first paragraph gives the security grounds in one sentence that points to #15 and QubesOS/qubes-issues#11386.

## Part 2: #15 revision
Checks:
- B1. `sqv --keyring <Gentoo keys> <sig> <file>` for the stage3 and the Portage snapshot. Drop the import of the Gentoo keys into the GnuPG keyring. `gpg` stays only for the opt-in `GENTOO_MIRROR` binhost check, which uses fepitre's own key (its binhost no longer answers).
- B2. B1 plus the binhost check, removing `GPG_KEYRING`/`GPG_OPTS`. Cleaner, but it changes an opt-in path nobody asked about, which we can't test with a real signature.
- B3. `sqv` with a `gpg` fallback, like `verify-file`. The fallback keeps the expired-key acceptance and adds code.
- Choice: B1, the scope we proposed on 14 Dec and she agreed to. The key path goes into one variable used by both calls (one place).
Keys:
- K1. Replace the file with Gentoo's current version of the same file, `keys/gentoo-release.asc.20260125`, byte for byte. This is the maintainer's convention, and anyone can check it against Gentoo's Manifest.
- K2. Export only the two keys the script needs (`13EB...2910` stage3, `DCD0...BF6D` Portage). Narrower trust, but a custom file nobody can compare with Gentoo's.
- Choice: K1. Fingerprints come from Gentoo's official list (www.gentoo.org/downloads/signatures/) and are cross-checked on keyserver.ubuntu.com and against the Manifest hash. The proof shows whether `sqv` ignores the DSA1024 key in the file.
Commits (the repository has no test suite or lint job, so there are no test commits):
1. `prepare-chroot-base: verify the stage3 detached signature`, the pushed commit, tree `b6937a1`, written by Claude Opus 5.5 in this lane on 16 Dec. Kept as is.
2. `keys: update the Gentoo release keys`: the new file, the old one removed, the path updated; still `gpg`.
3. `prepare-chroot-base: verify Gentoo signatures with sqv`: stage3 and Portage.
Alternative: squash 2 and 3. Each commit runs on its own: 1 and 2 with `gpg`, 3 with `sqv`.
Title: keep `prepare-chroot-base: verify the stage3 detached signature [sec:low]`; the commits show the tool change.
Limit for the body: when Gentoo extends the keys past 2028-07-01, `sqv` rejects new signatures until `keys/` gets the new copies.
Order: push both PRs now. The #15 trailers are `Fixes QubesOS/qubes-issues#11386`, then `Requires: <builderv2 PR>` (filled in when that PR exists), then the disclosure sentence last. Until the images carry `sqv`, a build with #15 fails closed with "sqv: command not found", and Gentoo builds stop at the Portage listing today anyway.

## Part 3: reply on #15
One or two sentences to DemiMarie: #15 now checks both signatures with `sqv` against current keys, and the builderv2 PR adds `sequoia-sqv` to the images (link). Then the parenthesised disclosure.

## Verification (podman on aws2; aws3, aws4 and e2e1 don't answer)
- Images from builderv2 `a2cc57b`: stock and patched `fedora.Dockerfile`. `rpm -q sequoia-sqv`, `sqv --version`. `dnf install --assumeno` for the executor list and the mock list in Fedora 42.
- Stage3 arms (local server as distfiles.gentoo.org): `main` extracts a dummy tarball behind a forged `.DIGESTS`; the fix refuses it (real `.asc`, forged file as `.asc`, no `.asc`, `--help` name); fix reverted extracts it again; a one-byte-tampered real stage3 is refused; the fix in the stock image fails closed.
- Portage arm: a one-byte-tampered snapshot is refused.
- Real files: old checks on `main`, new checks on the fix, both from distfiles.gentoo.org and through the mirror gentoo.osuosl.org. Then `./qb -t gentoo-minimal template prep` up to `emerge --sync`. The one-line fix for the Portage listing bug is applied to every tree as a test-only commit. It is a separate bug with its own tracker note.
- Per-commit runs: commits 1 and 2 with `gpg`, commit 3 with `sqv`.
Out of scope (tracker notes): the listing fix, the HTTPS default, the binhost check.

## Decision after round 1 (round-1/RESPONSES.md)
- builderv2: A1, one commit adding `sequoia-sqv` to `fedora.Dockerfile`, `fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt` (the ansible copies are symlinks to it). Title `Install 'sequoia-sqv' in build container [feat:low]`: no security impact of its own. The commit body says why and ends with a bare `QubesOS/qubes-issues#11386` line.
- #15: B1 (gpg stays only for the binhost; fepitre's key there has SHA-1 self-signatures, which Fedora's policy refuses) and K1, in two commits. (1) `keys: update the Gentoo release keys`: `gentoo-release.asc.20260125` byte for byte, the old file removed, the import path updated. (2) `prepare-chroot-base: verify stage3 and Portage with sqv`: the detached `.asc` for the stage3, `sqv --keyring <keys> -- <sig> <file>` for both checks, no Gentoo import into gpg, `Fixes QubesOS/qubes-issues#11386`. The pushed gpg commit is replaced. Title: commit 2's subject plus `[sec:low]`.
- Bodies of both PRs: visible what and why, the bold Testing and verification spoiler, plain folds with the decisive lines only, the trailers, and the disclosure last.
- Arms added: F1 (`main` in a new container fails closed), T3 (a wrong `.gpgsig` for Portage), shellcheck of `main` against the branch, and the DSA-1024 probe (done: `sqv` refuses DSA-1024, `gpg` accepts it).

# Round 1 (plan): responses

Critic: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`), 5 blocking and 6 non-blocking points. GPT 6.3 Astra returned an empty answer after 11 s, which doesn't count. Author of the plan and of these answers: Claude Opus 5.5.

## Blocking

1. Companion PR tagged `[sec:low]`. Accepted. The builderv2 change fixes nothing in builderv2 by itself. `fetch/__init__.py` runs `verify-file` through a `LocalExecutor` on the host ("Keep executor workflow if we move verification of files in another cage type"), and the host lists already carry `sqv`. New tag `[feat:low]`. The body says in plain words that the Fedora executor images and the Qubes executor list need `sqv` for QubesOS/qubes-builder-gentoo#15. The commit carries a bare `QubesOS/qubes-issues#11386` line, not `Fixes`. Pacing: our builderv2 #272 is open with no maintainer answer. This PR is the dependency of the security fix in #15 that DemiMarie, a Qubes developer, asked for on #15. The item says so in its notes, is marked `priority: maintainer`, and leaves the decision to the judge.
2. Three-commit stack with a superseded `gpg` commit. Accepted. Two commits: (1) `keys: update the Gentoo release keys`; (2) the stage3 detached signature and `sqv` for both checks, with `Fixes QubesOS/qubes-issues#11386`. The pushed `gpg` commit is replaced in one force-push, as C5.2 asks. Each commit is run where its tool works: commit 1 with `gpg`, with root's GnuPG home made by an earlier `gpg` call; commit 2 in a new container. On the DSA key in commit 1: `gpg` on `main` already accepts that key's signatures (expired, with a note), so commit 1 doesn't widen what `gpg` accepts. With commit 2, `sqv` refuses the key (point 4).
3. GnuPG home of the `gpg` arms. Accepted. Every `gpg` arm names its home. "existing" means root's home was created by an earlier `gpg` call before the build; the keys then go into the keybox daemon (tracker note `gpg-keyboxd-fresh-home.md`). "fresh" means a new container. New arm F1: `main` in a new container, which must fail closed with "No public key". A2 and R2 run the fix in a new container. The Testing spoiler names both setups.
4. DSA-1024 negative test. Accepted and run (`dsa1024-probe.log`, Fedora 42 image, `sequoia-sqv-1.3.0-6.fc42`). A DSA-1024 key with a SHA-512 self-signature and a SHA-512 signature over a file: `sqv` exits 1 with "Policy rejected asymmetric algorithm because: DSA1024 is not considered secure", and `gpg --verify` says "Good signature" and exits 0. `sq inspect` of Gentoo's file marks `D99E...2058` "Invalid: Policy rejected asymmetric algorithm: DSA1024 is not considered secure". The policy is Fedora's DEFAULT, whose `sequoia.config` says `dsa1024 = "never"`. K1 stays, and the K2 fallback isn't needed.
5. Trailer order and the two fold tiers. Accepted. The plan now says: visible what and why, then the bold Testing and verification spoiler, then plain folds with the decisive lines only, then `Fixes QubesOS/qubes-issues#11386`, `Requires: <builderv2 PR>`, and the disclosure sentence last.

## Non-blocking

1. `readlink -f` for the key path. Rejected: no caller passes a relative path. builderv2 sets `TEMPLATE_CONTENT_DIR` from `executor.get_sources_dir()`, which is `/builder/sources` (`qubesbuilder/plugins/template/__init__.py`, Gentoo branch; `executors/__init__.py` line 70). The legacy builder sets it from `GENTOO_PLUGIN_DIR`, which `Makefile.builder` builds with `$(abspath ...)` (`prepare-chroot-builder`). A relative path would need a hypothetical caller (C3.8 d).
2. `--` before the file names. Accepted. `sqv` 1.3.0 takes it: `sqv-probes.log` probe 2 reads `--help` as a file name. Both `sqv` calls get it.
3. Outdated title. Accepted. The title becomes the fix commit's subject plus the tag: `prepare-chroot-base: verify stage3 and Portage with sqv [sec:low]`.
4. Expiry sentence. Accepted: "`sqv` will reject signatures made after 2028-07-01, when these copies expire, until `keys/` gets newer copies."
5. Portage arms, shellcheck, symlinks. Accepted. T2 must show "Wrong signature for portage-..." and no `md5sum` line. New T3 serves the stage3's `.asc` as the Portage `.gpgsig` and must be refused. `shellcheck -e SC1117 prepare-chroot-base` is compared between `main` and the branch. The two ansible copies of the executor list are symlinks (`git ls-files -s`: mode 120000, `ansible/roles/builder-executor-template/files/` and `builder-qube-template/files/`), and the change edits only the real file. The test-only listing commit is named in the Testing spoiler and is absent from the pushed branch.
6. Minor accuracy and hygiene. Accepted. The builderv2 commit body names both Dockerfiles and the executor list. The reply names the Fedora images and the Qubes executor list. No host, lab or tool names go into public text.

Diff size against the base: no code yet, so nothing to compare in this round.
