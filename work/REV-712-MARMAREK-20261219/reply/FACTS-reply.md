# Facts for the reply to marmarek on QubesOS/qubes-core-agent-linux#712

Where it goes: a reply in marmarek's inline review thread on `archlinux/PKGBUILD.install` line 419 (review comment 4989163700),
posted after the revised commit is pushed.

His comment, verbatim: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?"
His review: CHANGES_REQUESTED, no body.

The answer, in order:
1. Yes, he is right. `--gpgdir` was there so that every step used the same directory as the ramfs test, /etc/pacman.d/gnupg, where
   this package's fstab line mounts the ramfs. With GPGDir moved in pacman.conf, that repaired a keyring pacman doesn't read, and
   pacman kept trusting the published key (shown on the test system: the test package signed with that key still installed).
2. What changed in the revised commit: `--gpgdir` is gone, so `pacman-key` uses the keyring from pacman.conf, and the fingerprint
   is now looked up in that keyring too. Only the ramfs test and the bind mount stay on /etc/pacman.d/gnupg.
3. Tested with GPGDir moved to another directory: pacman now refuses the package signed with the published key. (The details and
   the logs are in the PR's testing section and on the proof page; the reply doesn't need them.)

Constraints: one or two short sentences, the answer first, no recap of the review, no list, no headings, no thanks or helpdesk
phrases. It ends with exactly this disclosure, as its own last sentence:
Written with AI assistance (change by Claude Opus 5.5, reviewed by GPT 6.3 Astra; reply drafted by Claude Opus 5.5).
