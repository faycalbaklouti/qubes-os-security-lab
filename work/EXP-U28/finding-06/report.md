# Finding 06: verifying-signatures.rst tells users that the "Good signature" line is what matters, but a look-alike key produces the same line

**Page:** `project-security/verifying-signatures.rst`, section "How to verify detached PGP signatures on Qubes ISOs" (qubes-doc `main` at `43dfee9c`).
**Tested on:** aws4 host (Ubuntu, GnuPG 2.4.4, libgcrypt 1.10.3, boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`) with the real `Qubes-R4.3.2-x86_64.iso` (8459569152 bytes) and its `.asc` (byte-identical to a fresh download from ftp.qubes-os.org), keys fetched with the page's own `--fetch-keys` commands from keys.qubes-os.org.

## What the page says

After the prerequisite steps, the ISO section shows `gpg2 -v --verify Qubes-RX-x86_64.iso.asc Qubes-RX-x86_64.iso` with old GnuPG 1 output and says: "What matters is the line that says ``Good signature from "Qubes OS Release X Signing Key"``. This confirms that the signature on the ISO is good."

## What happens

With the page's whole setup done (QMSK fingerprint checked, trust set to ultimate with the page's `--edit-key ... trust` dialogue, RSK fetched and shown as `[  full  ]` with a `sig!` from the QMSK), gpg prints:

    genuine ISO:                gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [full]
    file signed by a look-alike key with the same user ID:
                                gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [unknown]
                                gpg: WARNING: This key is not certified with a trusted signature!

Both runs exit with status 0. The look-alike key is a fresh RSA key whose user ID is the same string; anyone can make one. The line the page tells the reader to look for appears in both cases; only the validity in brackets and the warning tell them apart, and the page's sample output (GnuPG 1) shows no validity at all. The rest of the page does ask for the `[full]` check, but in the RSK section, not where the ISO result is read.

Changing one byte of the image still gives `BAD signature` (exit 1), and the page's re-verify command (`dd ... iflag=count_bytes | gpg -v --verify ... -`) works as written on a drive image that is larger than the ISO.

## Who is affected

A user who downloads the ISO, signature and RSK from a malicious mirror or download page and skips or misreads the RSK authentication step, then reads only the line the page says matters. Severity is low: the prerequisite steps on the same page, followed fully, show `[unknown]` for a look-alike key. Kind: documentation hardening.

## Fix

Patch `patch/0003-verifying-signatures-say-that-a-good-ISO-signature-m.patch` (branch `u28-verify-iso-validity`, commit `0b6837fc`, unsigned): show current gpg output with `[full]` (the re-verify section on the same page already does), say that the line must end with `[full]` or `[ultimate]`, and what `[unknown]` plus the warning mean. 6 insertions, 6 deletions. Sphinx build: no new warnings.

## Evidence

- `poc/L9-signatures.sh`, `poc/L9-signatures.txt` (first run: keys, ISO, re-verify, one-byte change, look-alike key), `poc/L9b-signatures.sh`, `poc/L9b-signatures.txt` (trust step as the page does it, then genuine and look-alike results side by side). In the first run the harness fed the `--edit-key` dialogue without `--no-tty`, so trust was not set and the genuine ISO also showed `[unknown]`; the second run corrects that.
- Evidence tier: real gpg on the real 4.3.2 ISO and the published keys.

## Duplicate check

qubes-issues and qubes-doc searched for "not certified with a trusted signature" and "Good signature": no report about this page. Open qubes-doc PR #1761 adds a paragraph about `.DIGESTS.asc` right after the lines this patch changes; whichever lands second needs a trivial rebase. Tracker at `33d4c83`: only scripts that run the same gpg command, nothing about the page.
