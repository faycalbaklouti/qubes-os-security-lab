Title: PassRead: return the exit status of pass, not of cat

When `pass` can't decrypt an entry (no secret key, smartcard not inserted, pinentry cancelled), `qvm-pass get ENTRY` prints the gpg error but exits 0 with empty output. Scripts that check the exit status then carry on with an empty password.

In `ruddo.PassRead`, the `get` branch stores the status of `pass` in `ret`, copies stderr with `cat`, and then runs `exit $?`, which is the status of `cat`. This changes it to `exit $ret`. The "not in the password store" case still exits 8.

Tested in a Debian 12 container with real `pass` and `gpg`, feeding the service the same base64 input `qvm-pass` sends:

| Entry | master | this PR |
|---|---|---|
| decrypts fine | prints it, exit 0 | prints it, exit 0 |
| not in store | exit 8 | exit 8 |
| encrypted to a key we don't have | exit 0, empty | exit 2, empty |

Written with AI assistance.
