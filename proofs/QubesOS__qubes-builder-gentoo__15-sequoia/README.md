# qubes-builder-gentoo#15: `sqv` and `gpg` on Gentoo's stage3 and Portage signatures

The Sequoia signature verifier rejects Gentoo's current stage3 and Portage signatures when it gets the key file that qubes-builder-gentoo ships. It accepts both with Gentoo's current keys. GnuPG accepts the stage3 signature with the shipped key file: it prints a note that the key has expired and exits 0. The tools were `sqv` 1.3.0 and `gpg` 2.4.9. The runs below back the answer to "Should Sequoia be used instead?" on QubesOS/qubes-builder-gentoo#15.

## What was run

The commands ran on 14 Dec 2026 in a container of the Fedora 42 image that qubes-builderv2 pins for its executor ([fedora.Dockerfile](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dockerfiles/fedora.Dockerfile), line 1). The log records only the release name of the image, not its digest. The tools came from the Fedora repositories: `sequoia-sqv-1.3.0-6.fc42` and `gnupg2-2.4.9-2.fc42`.

| Name in the log | What it is |
|---|---|
| `/keys/gentoo-release.asc.20200704` | the key file from qubes-builder-gentoo `main` ([c668a71](https://github.com/QubesOS/qubes-builder-gentoo/blob/c668a7141f33dcf48314ce69541f9b95260cad68/keys/gentoo-release.asc.20200704)) |
| `/g/service-keys.gpg` | Gentoo's current keys, from https://qa-reports.gentoo.org/output/service-keys.gpg |
| `stage3-amd64-systemd-20261213T170451Z.tar.xz` and its `.asc` | from https://distfiles.gentoo.org/releases/amd64/autobuilds/20261213T170451Z/ |
| `portage-20261213.tar.bz2` and its `.gpgsig` | from https://distfiles.gentoo.org/snapshots/ |

The log starts with the sha256 of each file. Every command verifies a detached signature against the file it signs. `sqv` got the key file on its command line. `gpg` and `gpgv` used a new, empty keyring that held only the shipped key file. The test script set it up with these two commands, which the log doesn't show:

```
export GNUPGHOME=$(mktemp -d)
gpg --batch -q --import /keys/gentoo-release.asc.20200704 2>/dev/null
```

## Results

| Signature | Key file | Tool | Exit status | Message |
|---|---|---|---|---|
| stage3 | shipped | `sqv` | 1 | primary key expired on 2022-01-01 |
| stage3 | Gentoo's current keys | `sqv` | 0 | prints the fingerprint `13EB...2910` |
| Portage | shipped | `sqv` | 1 | key binding uses SHA1 |
| Portage | Gentoo's current keys | `sqv` | 0 | prints the fingerprint `DCD0...BF6D` |
| stage3 | shipped | `gpg --verify` | 0 | "Note: This key has expired!" |
| stage3 | shipped | `gpgv` | 0 | "Good signature" |

For each signature, the rejected and the accepted `sqv` run name the same primary key. So Gentoo's current keys hold newer copies of the two keys in the shipped file.

Two of the three runs on the stage3 signature with the shipped key file, with the file names shortened to `stage3.tar.xz`:

```
$ sqv --keyring /keys/gentoo-release.asc.20200704 stage3.tar.xz.asc stage3.tar.xz
Signing key on 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 is bad:
           The primary key is not live
  because: Expired on 2022-01-01T12:00:02Z
rc=1

$ gpg --batch --verify stage3.tar.xz.asc stage3.tar.xz
gpg: Signature made Sun Dec 13 18:21:04 2026 UTC
gpg:                using RSA key 534E4209AB49EEE1C19D96162C44695DB9F6043D
gpg: Good signature from "Gentoo Linux Release Engineering (Automated Weekly Release Key) <releng@gentoo.org>" [expired]
gpg: Signature notation: manu=2,2.5+1.12,2,2
gpg: Note: This key has expired!
Primary key fingerprint: 13EB BDBE DE7A 1277 5DFD  B1BA BB57 2E0E 2D18 2910
     Subkey fingerprint: 534E 4209 AB49 EEE1 C19D  9616 2C44 695D B9F6 043D
rc=0
```

[sqv-gpg.log](sqv-gpg.log) has the complete output of all six runs with the full file names.

## Limits

- The commands ran on the downloaded files directly. No changed `prepare-chroot-base` was built or run.
- `gpg` was run on the stage3 signature only, not on the Portage one.
- The log is an excerpt of a longer run. Its section numbers are those of that run. Sections 3, 5, 6, 8 and 9 are left out. In that order, they tested a modified tarball, the clearsigned `.DIGESTS` file, `sq verify`, a key file with only the release key, and the package list of the executor. One line that identifies the test host is left out too.
- Section 7 of the log is titled "what the script does today". That refers to the tool and the key file. For stage3, the script on the main branch checks the signed `.DIGESTS` file with GnuPG, not the detached signature.

Models used: verification by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
