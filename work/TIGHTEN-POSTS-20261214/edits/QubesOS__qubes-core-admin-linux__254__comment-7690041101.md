I've reworked this as you suggested and replaced the earlier commit: qubes-dom0-update exports the keys of the repositories the run uses and removes them after the transfer, and qubes-receive-updates verifies against those keys only, one transfer at a time. A small tested helper, `qubes-export-repo-keys`, follows the run's repository options, `--releasever` included, so qubes-dist-upgrade gets the next release's key. On release4.3 this needs a manual merge; I can open a backport PR.

Written with AI assistance.
