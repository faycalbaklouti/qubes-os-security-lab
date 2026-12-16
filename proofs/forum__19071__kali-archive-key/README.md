# The Kali template forum guide installs a key that can't verify the Kali repository any more

The guide is "Creating a Kali Linux TemplateVM", [forum topic 19071](https://forum.qubes-os.org/t/19071). It fetches the archive key from `keys.openpgp.org` for the template, but that step now exports an empty file. Another keyserver returns the 2012 key, but Kali has signed its archive with a newer key since April 2025. So a template built with the guide can't verify Kali's repository index. No security impact is claimed: apt refuses an index it can't verify, so nothing unsigned is installed. A reader might mark the repository as trusted to bypass the error.

## What the guide says

Section "Get Kali Linux PGP key", step 1, in a disposable:

```sh
gpg --keyserver hkps://keys.openpgp.org --recv-key 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6
gpg --list-keys --with-fingerprint 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6
gpg --export --armor 44C6513A8E4FB3D30875F758ED444FF07D8D0BF6 > kali-key.asc
```

The key is then installed in the template as `/etc/apt/trusted.gpg.d/kali-key.gpg`.

## Result

Checked on a Linux host against the real Kali archive index `kali-rolling/InRelease`, dated 14 December 2026 12:15 UTC. The first row is from run 1 of [kali-key-check.log](kali-key-check.log), the others from run 2:

| Step | Result |
|---|---|
| Step 1 as written | `new key but contains no user ID - skipped`, then `WARNING: nothing exported`. The key file is empty. |
| The same key from `keyserver.ubuntu.com` | "Kali Linux Repository", created 2012-03-05, expires 2027-02-04 |
| Today's index, checked with that key only | `Can't check signature: No public key`, `gpgv` exit code 2. The index is signed with key `827C8569F2518CC677FECA1AED65462EC8D5E4C5`. |
| The same index, checked with Kali's current keyring from `archive.kali.org` | `Good signature from "Kali Linux Archive Automatic Signing Key (2025)"`, exit code 0 |

```text
--- verified with the guide's key only
gpgv rc=2
gpgv: Signature made Mon 14 Dec 2026 12:15:23 PM UTC
gpgv:                using RSA key 827C8569F2518CC677FECA1AED65462EC8D5E4C5
gpgv: Can't check signature: No public key
```

The first run didn't follow a redirect, so its `gpgv` output is excluded. The verifier reproduced every result on another host ([kali-and-repodata-checks.log](../QubesOS__qubes-doc__recipe-verification-runs/kali-and-repodata-checks.log)). Both runs measured the SHA-1 `603374c107a90a69d983dbcb4d31e0d6eedfc325` for the current keyring, the checksum that Kali gives in its [announcement of the new key](https://www.kali.org/blog/new-kali-archive-signing-key/). That key was created on 17 April 2025.

## What else the guide changes

The guide correctly warns that adding repositories extends trust to their providers. It also puts the key in `trusted.gpg.d`, where apt accepts it for every repository of the template, not only for Kali's. A `signed-by=` option in the sources line would limit it. In a template that uses only Kali's repositories, that difference is small.

## A suggested correction for the guide

In the disposable, download `https://archive.kali.org/archive-keyring.gpg` and compare its SHA-1 with Kali's announcement. Check that `gpg --show-keys archive-keyring.gpg` lists `827C 8569 F251 8CC6 77FE CA1A ED65 462E C8D5 E4C5`. Then copy it to the template as `/usr/share/keyrings/kali-archive-keyring.gpg` and name it with `signed-by=` in the Kali sources line. These steps were not run in a template.

## Setup

The checks ran outside Qubes OS, on a Linux host with GnuPG, because the result depends only on the key and the repository's signature. No template was built. The guide was read on 14 December 2026, when it was rank 17 of the forum's guides by views (15,242 views). Its first post was last edited on 15 August 2023.

## Files

- [kali-key-check.sh](kali-key-check.sh), [kali-key-check.log](kali-key-check.log): the two runs.

Work paths were replaced with `<workdir>`. Nothing else was changed.

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon, text by Claude Opus 5.5, review of the text by GPT 6.3 Astra.

Written with AI assistance.
