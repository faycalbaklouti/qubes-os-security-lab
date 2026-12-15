TITLE: verifying-signatures: say that a good ISO signature must come from an authenticated key [<kind>:<priority> set by the priority judge]

The ISO section says that what matters is the line `Good signature from "Qubes OS Release X Signing Key"`. gpg prints that same line for any key with that user ID, including one nobody authenticated. Only the validity in brackets and a warning tell them apart, and gpg exits with status 0 either way.

With the keyring set up as this page describes (QMSK trusted, release key shown as `[full]`), GnuPG 2.4.4 gives:

```
real 4.3.2 ISO:              gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [full]
file signed by another key
with the same user ID:       gpg: Good signature from "Qubes OS Release 4.3 Signing Key" [unknown]
                             gpg: WARNING: This key is not certified with a trusted signature!
```

This updates the sample output to current gpg (the re-verify section already shows `[full]`) and says what `[unknown]` means.

<details><summary>Full run (key import, trust, ISO, look-alike key)</summary>

PROOF_TRACE_PLACEHOLDER: finding-06/poc/L9b-signatures.txt

</details>

Written with AI assistance.
