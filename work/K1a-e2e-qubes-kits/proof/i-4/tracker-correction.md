# Correction for the tracker: Split-GPG self-check and clean-up

The published "Am I affected?" check and clean-up for classic Split-GPG trust poisoning do not work on current GnuPG. Tested live on Qubes OS 4.3.2 with GnuPG 2.4.9 (fedora-44 template) between real qubes, and by the judge with GnuPG 2.4.5 and 2.4.7. Log: `phase-shipped.log` (sections 5 and 6), same result in `phase-main.log`.

| Published text | What happens after a client sent `--trusted-key` |
|---|---|
| awk check (`$2=="u" && $9!="u"`) | Prints nothing. `--list-keys` shows the planted key with validity `u` **and** ownertrust `u`. |
| `gpg --batch --update-trustdb` | Exit 0, clients still get `TRUST_ULTIMATE`. |
| (also tried) `gpg --batch --check-trustdb` | "no need for a trustdb check", still `TRUST_ULTIMATE`. |
| Corrected check below | Prints the planted key's fingerprint. |
| Corrected clean-up below | "changing ownertrust from 6 to 2", clients get `TRUST_UNDEFINED`, check prints nothing. |

So GnuPG does store ownertrust 6 for the planted key, but `--export-ownertrust` leaves it out. The corrected check uses exactly that difference.

## Files and places to change

- `advisories/WORKAROUNDS.md`, section 11: replace the "In the vault qube - has trust already been planted?" block and the "Clean up, if the check reported a key" block with the text below.
- `advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md`, line 40 ("How long it lasts"): replace with: "In a live test on Qubes OS 4.3.2 (GnuPG 2.4.9) the planted trust survived later normal use, `gpg --update-trustdb` and `gpg --check-trustdb`. It is cleared only by resetting that key's ownertrust (see WORKAROUNDS.md section 11). It does not appear in `gpg --export-ownertrust`; the check in section 11 uses that." The earlier GnuPG 2.4.4 statement that `--update-trustdb` cleared it is not reproduced on 2.4.5, 2.4.7 or 2.4.9; keep it only as a dated note if at all.
- Same file, line 106: "The check and the clean-up were both tested against real GnuPG 2.4.4" becomes "The check and the clean-up in section 11 were tested live on Qubes OS 4.3.2 with GnuPG 2.4.9 (proof link)."

## Replacement text for WORKAROUNDS.md section 11

**In the vault qube** - has trust already been planted?

```bash
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
```

Run it in bash as the user that owns the vault's keyring. It prints the fingerprint of every key that GnuPG treats as ultimately trusted although `gpg --export-ownertrust` doesn't list it as ultimate. No output is the good result. Keys you marked as ultimately trusted yourself are not reported. A key you trust with a `trusted-key` line in `gpg.conf` is reported too; ignore that one.

### Clean up, if the check printed a key

In the **vault qube**, for each fingerprint the check printed:

```bash
echo '<FINGERPRINT>:2:' | gpg --batch --import-ownertrust
```

This sets that key's ownertrust to "I don't know" (`2`), which is what a key you never trusted behaves like. Then run the check again; it must print nothing. `gpg --update-trustdb` and `gpg --check-trustdb` do **not** remove planted trust.

The key can be planted again for as long as a compromised client keeps its access, so also do the next step.
