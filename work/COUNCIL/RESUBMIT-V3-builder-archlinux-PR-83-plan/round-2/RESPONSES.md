# Responses to council RESUBMIT-V3-builder-archlinux-PR-83-plan, round 2 (patch)

Critic: openai/gpt-6.3-astra (actual: gpt-6.3-astra), 2 blocking points. Author: Claude Opus 5.5.
Diff against base 02f6d3b: +16/-3 before this round, +16/-3 after it. Only comments and the commit message changed. Final commit dcc84e55, tree bccb8e26.

## Blocking

1. The installed-template test was missing, along with the guide's builderv2 command. Accepted, done.
   - builderv2 command: `./qb --builder-conf builder.yml -t archlinux-pr83qb template prep build` with builderv2 12fc331. It used the local executor inside the Qubes CI container. Component builder-archlinux came from the PR branch at dcc84e55 (tree bccb8e26), with `verification-mode: insecure-skip-checking` because the branch isn't signed yet. Config: use-qubes-repo 4.3 testing, template-root-with-partitions default. Result: prep and build succeeded (`QB-EXIT=0`, RPM `qubes-template-archlinux-pr83qb-4.3.0-202612160150.noarch.rpm`, sha256 `3631e5ee...`). The built root image has only README in an immutable private-keys-v1.d, 0 secret key files and 0 gpg secret keys. Its keyring is identical to stock's, including expiry and owner trust.
   - Installed template: the stock RPM (harness build of 02f6d3b) and the final RPM (the `./qb` build above) were installed with `qvm-template install --nogpgcheck` on a Qubes OS 4.3.2 test system and booted. Results, read from the disk beneath the runtime ramfs through a bind mount: stock has 1 secret key file of 3787 bytes in a directory without +i; final has 0 files besides README, in an immutable directory. Both have the ramfs mounted on private-keys-v1.d at runtime. With `LocalFileSigLevel = Required`, both installed the signed Arch package `tree-2.3.2-1` and reinstalled the signed Qubes package `qubes-vm-passwordless-root-4.3.48-1` (rc 0), and refused the same `tree` package signed by a throwaway key (rc 1). The test system has no network for templates, so the packages were copied in instead of downloaded. Both templates were removed afterwards. The direct make-target runs stay as supporting evidence for the stock, reverted and reuse arms.
2. The keyring comparison left out expiry. Accepted, done. keyring-dump.sh prints fingerprint, validity, expiry and capabilities (D = disabled) for every key except the local master keys, plus the owner trust list. The stock, fix, reverted and reuse images and the `./qb` final image are all identical to each other: 182 keys, 83 with full validity, 38 disabled, 16 expired, 43 owner trust entries. The three fingerprints that differed in round 1 (209A36D4..., 601F20F1..., CCB34EBB...) expire on 2028-12-31, 2027-11-26 and 2027-12-31 in all of those images. They expire on 2026-12-31 only in the first candidate without the populate step.

## Non-blocking

- Keep the one-argument change. Kept.
- Keep the extra populate right after pacstrap, and record the install script's error and the populate that follows. Kept. The fix build log shows `==> ERROR: There is no secret key available to sign with.` during pacstrap, then `--> Initializing pacman keychain of INSTALL_DIR...` and `-> Locally signed 5 keys.`
- Keep the single 04 call, the stdin redirect, `--lsign` and the SC2016 directive. Kept.
- Keep the trap diagnostic and `|| true`, with no cleanup in 00_prepare.sh. Kept.
- Distinguish the old key in the cache from the image. Done. In the reuse arm the cached bootstrap still holds the stale stock key (1 file, kept hidden under the ramfs during pacstrap), and the image has 0 key files.
- Separate the secret key from the master public key in the subject, the message and the comments. Accepted. The subject is now `arch-chroot-lite: keep the pacman secret key out of the image` (61 characters; the repository's p90 is 70). The comments say "secret key". The PR title in the queue item follows the subject.
- Commit message: cause first, the regression reference second, the bootstrap cleanup in its own paragraph, present tense. Accepted and applied. style-check gives 0 failures and 0 warnings.
- Keep the structure and the bare issue line. Kept.
