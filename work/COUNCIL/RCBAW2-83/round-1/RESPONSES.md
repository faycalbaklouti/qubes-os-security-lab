# Round 1 responses (plan), RCBAW2-83

Round 1 was incomplete: GPT 6.3 Astra answered; Gemini 4 Neon and Gemini 4 Carbon timed out after 900 s and returned nothing. Round 2 therefore puts the revised plan and the patch in front of all critics together.

## GPT 6.3 Astra, blocking

1. Keyring restored only when USE_QUBES_REPO_VERSION is set. Accepted, fixed in the owner. use-qubes-repo defaults to {} (builderv2 qubesbuilder/config.py:118) and the main example configs do not set it, so the variable can be empty. The populate moved out of 04_install_qubes.sh to 01_install_core.sh, right after prepare-chroot-base: that is where pacstrap creates the template keyring, it runs in every template build, and it is the template-only script that already handles the volatile key (unset SKIP_VOLATILE_SECRET_KEY_DIR). prepare-chroot-base itself was not used because the legacy package builder (prepare-chroot-builder:41) shares it. 04 keeps only init, add and lsign in one call, inside its condition. Shortstat: +8/-3 (round-1 draft) to +13/-3.
2. Verification must show keyring state in the image. Accepted. The image check (inspect-arm.sh) reads the finished root image and reports: secret key files under private-keys-v1.d, the immutable flag, the Qubes R4.3 key validity, keys of the installed archlinux.gpg missing from the template keyring, archlinux-trusted master keys valid, archlinux-revoked keys disabled. It runs on stock, the final tree, the final tree with "$1" reverted, and the current PR head (no populate at all), and the bootstrap's and the installed archlinux-keyring versions are recorded so the comparison says whether this month's bootstrap differs. Package verification from both repositories is checked by running pacman in the built templates.
3. Regression coverage. Accepted in part. Done: podman executor builds of four arms; a kept-cache test on ext4 (real immutable flag) that runs 00_prepare.sh's refresh and the local executor's cleanup steps (shutil.rmtree, then sudo rm -rf) with and without the trap; the skip path (SKIP_VOLATILE_SECRET_KEY_DIR=true, used by legacy package builds); a boot of the built template on Qubes OS 4.3.2 when a lab has room. Not done, with reasons: the docker executor is exercised by the repository's own GitLab CI on push (the current PR head, which also sets the immutable flag in the bootstrap and the template, passed there in job 18902108476); the qubes executor runs each stage in a disposable that is discarded, and no Qubes builder lab was available; both are recorded as untested in FACTS.md.

## GPT 6.3 Astra, non-blocking

- Path correction at the sole caller, no argument guard, no mount-mode change: accepted (already the plan).
- One call for operations that need the same volatile key, fingerprint as a positional argument, existing redirect, && chain: accepted (04 hunk).
- Bootstrap cleanup in one place, keep the exit status, clear only the bootstrap dir: accepted; exit_prepare keeps local exit_code and exit $exit_code; the early exit and skip path are covered by the cache test.
- "repeats what the immutable dir already guarantees" overstates: accepted for the texts; FACTS.md says the immutable dir stops new files there and doesn't check existing files.
- Lead with the user-visible problem: accepted for the prose step (FACTS.md symptom line first).
- "only 04 needs the secret key across two calls" conflates import and signing: accepted; wording now "signing the Qubes key needs the secret key that --init made in the same call".
- "Container executors are unaffected" generalizes podman: accepted; FACTS.md says what was tested (podman) and that docker is covered by GitLab CI.
- Drafting history out of commit and PR: accepted; model attribution only in the disclosure line.
- One commit, imperative subject, bare issue line last, no co-author trailer: accepted (commit 2fcea4b).
