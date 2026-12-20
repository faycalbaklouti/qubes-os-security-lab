`--gpgdir` kept every step on /etc/pacman.d/gnupg, where the ramfs is, so with GPGDir moved pacman kept trusting the published key. Now `pacman-key` and the fingerprint lookup use the keyring from pacman.conf, and only the ramfs check and the bind mount stay on /etc/pacman.d/gnupg.

Written with AI assistance (change by Claude Opus 5.5 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and checked by GPT 6.3 Astra).
