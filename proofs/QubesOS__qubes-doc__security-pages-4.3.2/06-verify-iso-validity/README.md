# qubes-doc: the ISO verification section accepts any "Good signature" line

`project-security/verifying-signatures.rst` tells the reader that, when verifying an ISO, "What matters is the line that says `Good signature from "Qubes OS Release X Signing Key"`". gpg prints that line for any key with that user ID, including one nobody authenticated, and exits with status 0. Checked with real gpg and the published Qubes OS 4.3.2 ISO against qubes-doc `main` at `43dfee9c` (9 Dec 2026).

## On what grounds this is a security item

The attacker is whoever serves the download: a mirror, a compromised download page, or someone on the network path. They control the ISO, its signature file and the key file offered next to them. The boundary is the authenticity of the installation image, which the page exists to protect.

The precondition is that the reader imports a key file from that source and judges the result by the page's sentence. gpg does add `[unknown]` and a warning in that case. The page's troubleshooting entry for that warning lists only harmless causes (no master key, trust not set). A reader who merely skipped the trust step sees exactly the same output for the genuine ISO (row S0 below). So the warning is easy to wave through.

What was shown: a file signed by a fresh key with the same user ID produces the line the page names, with exit status 0, in a keyring where every step of the page had been followed. A reader who heeds gpg's warning, or who notices the second key in the release key check, is not misled. No real installation was attempted.

## Environment

- Ubuntu 24.04, GnuPG 2.4.4 (`gpg2` on this system), libgcrypt 1.10.3. The page's commands are for any system, typically not Qubes.
- `Qubes-R4.3.2-x86_64.iso` (8,459,569,152 bytes, sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`) and its `.asc`, downloaded for this check. Keys fetched with the page's own `--fetch-keys` commands from keys.qubes-os.org.
- The second party made a fresh RSA 4096 key with user ID `Qubes OS Release 4.3 Signing Key` and signed a 1 MiB file named like the ISO with it. Its key file holds the published release key plus the fresh key.

## Result (`logs/f06-signatures.txt`)

| Keyring | File | gpg prints | exit | page today | patched page |
|---|---|---|---|---|---|
| G: page followed with the published files | published ISO | `Good signature from "Qubes OS Release 4.3 Signing Key" [full]` | 0 | accept | accept |
| S0: published files, trust step skipped | published ISO | `Good signature ... [unknown]` and the warning | 0 | accept | reject |
| S1: page followed, the imported key file holds both keys | file signed by the fresh key | `Good signature ... [unknown]` and the warning | 0 | accept | reject |
| S1, same keyring | published ISO | `Good signature ... [full]` | 0 | accept | accept |
| S2: master key trusted, only the fresh key as release key | file signed by the fresh key | `Good signature ... [unknown]` and the warning | 0 | accept | reject |

In S1 the page's two release key checks both print the published key with the master key's signature and `[  full  ]`. The fresh key appears as a second block with `[ unknown]`:

```
$ gpg2 --check-signatures "Qubes OS Release 4.3 Signing Key"
pub   rsa4096 2024-04-10 [SC]
      F3FA3F99D6281F7B3A3E5E871C3D9B627F3FADA4
uid           [  full  ] Qubes OS Release 4.3 Signing Key
sig!3        1C3D9B627F3FADA4 2024-04-10  [self-signature]
sig!         DDFA1A3E36879494 2024-04-16  Qubes Master Signing Key

pub   rsa4096 2026-12-14 [SC]
      5C3A0B46E633928730691C2ECDCBD1B109297314
uid           [ unknown] Qubes OS Release 4.3 Signing Key
sig!3        CDCBD1B109297314 2026-12-14  [self-signature]

gpg: 3 good signatures
```

The page says of that output: "What matters is the line with a `sig!` prefix showing that the QMSK has signed this key." It is there. The ISO check on the other file then prints:

```
gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
[gpg exit 0]
```

## The patch

It replaces the GnuPG 1 sample, which shows no validity, by current output ending in `[full]`, as the re-verify section of the same page already does. It says the line must end with `[full]` or `[ultimate]`, and what `[unknown]` plus the warning mean. The new sample matches what GnuPG 2.4.4 printed in row G, except that gpg also starts with a line `gpg: enabled compatibility flags:`. The patch builds with Sphinx 8.1.3 in the strict mode Read the Docs uses, with no warning.

`patch/v2-verify-iso-validity.patch` is the version to send. `patch/first-version.patch` is the first version. It said an `[unknown]` result means the signature "was made by a key you have not authenticated", which is wrong for a reader who checked the key's fingerprint by hand without setting trust. The revision names both possibilities.

## Not tested

- Other GnuPG versions and front ends (Kleopatra, GPG Suite).
- Whether readers in practice ignore the warning.

## Files

- `logs/f06-signatures.txt`: the full run. `logs/f06a-lookalike.txt`: a first run of the second and third keyrings only.
- `scripts/21-f06-signatures.sh`: the script that produced it.
- `patch/`: both versions of the change (unsigned).
