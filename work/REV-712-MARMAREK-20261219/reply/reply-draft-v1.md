You're right: with GPGDir moved, `--gpgdir` repaired a keyring that pacman doesn't read, so pacman kept trusting the published key. I dropped it, so `pacman-key` and the fingerprint lookup now use pacman's keyring, and with GPGDir moved, pacman now refuses a package signed with the published key.

Written with AI assistance (change by Claude Opus 5.5, reviewed by GPT 6.3 Astra; reply drafted by Claude Opus 5.5).
