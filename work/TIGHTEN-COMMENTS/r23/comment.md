I reworked this as you suggested and replaced the earlier commit. The keyring is `/var/lib/qubes/updates/keyring.asc`, and `qubes-receive-updates` locks it, so one transfer runs at a time.

A small helper, `qubes-export-repo-keys`, picks the keys, so that part can be tested the way `qubes-check-reboot-required` is. The helper passes dnf the options for repositories, the release and variables that the UpdateVM's dnf also gets. That way the `--releasever` call in `qubes-dist-upgrade` gets the key of the release it asks for.

On `release4.3` the commit needs a manual merge. Do you want a backport PR?

Written with AI assistance (revision and tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2).
