Yes, `--gpgdir` tied every step to the ramfs path, so moving GPGDir left pacman trusting the published key. Now `pacman-key` and the fingerprint lookup use the configured keyring, and only the ramfs check and bind mount stay on /etc/pacman.d/gnupg.

Written with AI assistance (change by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
