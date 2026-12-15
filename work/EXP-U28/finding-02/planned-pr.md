TITLE: backup v4 emergency restore: verify every part before extracting it [<kind>:<priority> set by the priority judge]

The emergency restore steps pipe `scrypt dec` straight into `gzip -d | tar -xv`. scrypt checks a file's authentication tag only after it has written all of it, so a modified part of a backup is decrypted and extracted anyway. scrypt and gzip print an error, but tar writes the file and the pipeline exits with status 0.

On Qubes OS 4.3.2, one bit was flipped in the encrypted `private.img` part of a real backup, which needs no passphrase. Following steps 1 to 8 as written then restored a `private.img` that differs from the original in exactly that bit, with exit status 0.

`qvm-backup-restore` doesn't have this problem: it decrypts each part to a file and uses it only if scrypt succeeded. This change does the same in the manual steps. Step 8 first checks every part, writing nothing to disk, and the extraction runs only after it prints `All parts verified`. Step 6 decrypts `qubes.xml.000` to a file before decompressing it. Extraction still streams, so large qubes don't need extra disk space (#1052).

| Backup | page as written | this change |
|---|---|---|
| untouched | `private.img` restored, exit 0 | `All parts verified`, same `private.img` |
| one bit flipped | modified `private.img` restored, exit 0 | stops with scrypt's error, nothing extracted |
| several parts (230 MB of random data) | - | `All parts verified`, file matches its sha256 in the qube |

Tested with the backup tool and scrypt 1.3.3 from a Qubes OS 4.3.2 dom0, running the page's commands there (they only need scrypt, gzip and tar). Not tested on a separate non-Qubes machine.

<details><summary>Page as written, untouched and bit-flipped backup</summary>

PROOF_TRACE_PLACEHOLDER: finding-02/poc/L7-backup.txt

</details>

<details><summary>With this change, untouched and bit-flipped backup, page's step 8 again on the bit-flipped one, several parts</summary>

PROOF_TRACE_PLACEHOLDER: finding-02/poc/L7b-backup-fix.txt

</details>

Proof and raw logs: PROOF_URL_PLACEHOLDER

Written with AI assistance.
