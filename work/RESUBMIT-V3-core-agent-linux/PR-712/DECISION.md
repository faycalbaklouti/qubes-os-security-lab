# QubesOS/qubes-core-agent-linux#712: decision (RESUBMIT-V3, 16 Dec 2026)

**Rewrite, reusing the earlier rework as it is.** The posted head `ba4c3a6e` (4 files, +740 -1, written by Gemini 4 Neon) is
replaced by commit `d2ff8498ad7b4d9099a693cff0e2caf6f9d463ab` (tree `a65edfa3e1f2797cc69a39ff010731d0e4d99625`, 1 file, +27)
from lane RESUBMIT-CODE-core-agent-linux-w2b. That item was held only because it predates the standards of 15 Dec; its
decision, council (RCALW2B-712 rounds 1-6) and live proof still hold for this exact tree, and upstream main is still
`573c5c05`, its parent. Decided again by Claude Opus 5.5 (this lane) as code author.

## Security grounds

An attacker who controls one of the template's update mirrors can get a package of their choice installed as root in a
community Arch template, and with it in every qube based on it, because pacman trusts a master key whose secret part ships in
the public template package. A qube based on the template can also read that secret key from the root volume. Precondition:
a community Arch template built since qubes-builder-archlinux f077e5e (January 2021), its clones or standalones (opt-in).
Shown on Qubes OS 4.3.2 with the published template 202608190001: a repository signed with that key was installed before the
upgrade and refused after it.

## Why this code (from the w2b decision, re-read against the final file)

- Owner: `post_upgrade()` of the qubes-vm-core scriptlet makes the one-time repairs of an installed qube inline (the same
  file, lines 76-110 on main), and qubes-vm-core owns the ramfs line that is meant to keep the key off the disk.
- The block: if `private-keys-v1.d` is a ramfs, a bind mount shows the root volume below it; for each key file there, find
  the key with that keygrip, run `pacman-key --init` and `--populate` so the installed keyrings' keys get a local signature
  from a master key that exists only in the ramfs, then delete the old key with `pacman-key --delete` and its file. If
  signing fails, nothing is deleted and the next upgrade tries again.
- Reuse: the ramfs test and the two pacman-key calls are those of `populate_keyring()` in qubes-meta-packages, the
  maintainers' own code for this keyring. `pacman-key --init/--populate` in this repository: 0 places on base, 1 on head.
- Size: 27 insertions in one function; the posted head's 719-line program, ALPM hook, fstab change and fingerprint list
  are gone.

## Tests and the commit split

The PR changes a package scriptlet, for which the repository has no unit test, so there is no test commit. The w2b lane
ran 11 container cases on the R4.3 and R4.2 keyrings and the live arms on Qubes OS 4.3.2 for this exact file (proof folder).
`./run-tests` (35 OK) and CI's shellcheck line are clean on main and on `d2ff8498` (this lane's `ci/logs/`).

## Size

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions, 1 deletion; this commit 1 file changed,
27 insertions.

## Limits (unchanged)

- A system where only the key file was deleted by hand, with the keyring left as it was, is not detected; a custom GPGDir
  is not handled. The first upgrade must run while the ramfs is mounted, as in every running template.
- No R4.2 template ran live; its keyring ran in the container cases.
- New images are fixed in the builder (QubesOS/qubes-builder-archlinux#83, ours, open); each PR stands on its own.


## Revocation question (DemiMarie, 16 Dec 2026, issue comment 7776308040)

"Should this also import a revocation for the published keys?" No code change: a revocation adds no protection
beyond the PR. The repair deletes the key and gpg clears its ownertrust with it, so a copy that comes back later
(keyserver, WKD, by hand) is untrusted and pacman refuses its signatures, also after `pacman-key --populate` and
`--init`; gpg can't apply a revocation certificate to a deleted key, and a `-revoked` list only disables keys that
are still in the keyring. Sources and the container run: FACTS-revocation.md and revocation/. Reply queued as
RESUBMIT-V3-core-agent-linux-712-reply-demi (kind comment). Decided by Claude Opus 5.5.

Update after the pre-judge hold (16 Dec 18:13Z): PLAN.md (reply-demi/PLAN.md, options A-D) and a plan round
(council round 2, GPT 6.3 Astra) also chose A, narrowed: the answer is limited to pacman's default TrustedOnly, which
every repository of the template uses; under TrustAll a revocation would differ (source reading, untested), but
TrustAll doesn't stop a mirror operator anyway. Option B (keep the key, revoked) needs no fingerprint list; only C
does. FACTS-revocation.md sections 5-6 corrected. Still no code change. Decided by Claude Opus 5.5.
