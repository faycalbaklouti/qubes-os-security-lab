# PR #15: decision of 17 Dec 2026 (switch to sqv)

QubesOS/qubes-builder-gentoo#15, head `b5756abc3267641322f100f8f8ea9de3ed593229` on `fix/gentoo-digests-gpg-decrypt` (the 16 Dec revision, tree `b6937a1`, signed by the judge), base `main` at `c668a7141f33dcf48314ce69541f9b95260cad68`. Open, no review, no labels. Thread, read live on 17 Dec:
- DemiMarie, 14 Dec 16:53 UTC: "Should Sequoia be used instead?"
- ours, 14 Dec 19:20 UTC: yes. The switch needs current Gentoo keys in `keys/` and `sequoia-sqv` in the executor images, and we asked which option she wanted.
- ours, 16 Dec 09:11 UTC: we kept gpg for that reason.
- DemiMarie, 17 Dec 00:15 UTC: "`sequoia-sqv` in the images is a good idea."
Every post from our account carries a disclosure line, so the user posted nothing by hand.

## Asked for, and not asked for (C6.3)

Her comment in one sentence: put `sequoia-sqv` in the images, so that #15 can use `sqv` as our 14 Dec comment proposed.
- Asked for: `sequoia-sqv` in the qubes-builderv2 executor images (a new qubes-builderv2 PR), and #15 on `sqv` with current Gentoo keys. Our 14 Dec comment named both, and she agreed to the image part, the open question of 16 Dec.
- Not asked for, so left out: the binhost check (`GENTOO_MIRROR`, fepitre's key, which has SHA-1 self-signatures that Fedora's `sqv` policy refuses), the HTTPS default, the Portage listing bug, a GnuPG home for the script. Each of these has a tracker note already (`PR-15/tracker-notes/`).

## Decision: rewrite the branch as two commits

1. `keys: update the Gentoo release keys` (`6ae2679`, tree `0aada69`). It replaces `keys/gentoo-release.asc.20200704` (version 20200704 of Gentoo's `sec-keys/openpgp-keys-gentoo-release` file, added by fepitre in `4ca299e`) with version 20260125 of the same file, byte for byte, and updates the one path. The SHA512 of the distfile matches the Gentoo repository Manifest, from two Gentoo hosts. The four fingerprints match Gentoo's list at www.gentoo.org/downloads/signatures/ and keyserver.ubuntu.com (`keys-provenance.log`). gpg still does the checks in this commit.
2. `prepare-chroot-base: verify stage3 and Portage with sqv` (`70ce1fc`, tree `0178146`). The stage3 is verified against its detached `.asc` instead of the `.DIGESTS` hash lines (the #11386 fix). Both checks use `sqv --keyring <key file> -- <signature> <file>`. The Gentoo keys are no longer imported into GnuPG. `Fixes QubesOS/qubes-issues#11386`.

The pushed commit `b5756ab` (gpg on the detached signature) is replaced, not kept under the new commits. Its stage3 line would change twice in one PR (plan round 1, blocking point 2; C5.2). Commit 2 keeps its approach: the full paths, the detached signature and the removed hash parsing.

## Owner and duplication (C1.2, C3.7)

- Owner: the stage3 and Portage blocks of `prepare-chroot-base`, which download, check and extract as root.
- One key path variable, `GENTOO_KEYRING`, used by both `sqv` calls; no helper (one line each).
- `gpg $GPG_OPTS --verify`: 3 on `main` (stage3 `.DIGESTS`, Portage, binhost), 1 on the head (binhost). `sqv`: 0 on `main`, 2 on the head. Hash parsing (`awk`/`sha512sum`): 1 on `main`, 0 on the head. `gpg --import` of the Gentoo keys: 1 on `main`, 0 on the head. No place does the same job twice.
- `GPG_KEYRING` and `GPG_OPTS` stay for the binhost check.

## Size (C3.1, C6.4)

| Point | `git diff --shortstat main` | Script only (`git diff --numstat`) |
|---|---|---|
| PR head `b5756ab` (16 Dec) | 1 file changed, 2 insertions(+), 8 deletions(-) | +2 -8 |
| This revision (`70ce1fc`) | 3 files changed, 317 insertions(+), 432 deletions(-) | +4 -11 |

Against the 16 Dec head, the script changes by 3 added and 4 removed lines (`git diff --numstat b13bab7`): the key path variable replaces the `echo` and the GnuPG import (+1 -2), and the two checks move from `gpg` to `sqv` (+2 -2). The rest is the key file swap (313 added, 421 removed). The maintainer asked for this change, not for a smaller one, so C6.4 doesn't apply.

## Reuse (brief: reused code must be Claude's, with a readable transcript)

- Commit 2's approach (detached `.asc`, full paths, no hash parsing) comes from the 16 Dec commit `b13bab7`/`b5756ab`, written by Claude Opus 5.5 in this lane on 16 Dec. Its transcript is `/srv/lanes/RESUBMIT-V3-builder-gentoo/attempt-1/out.jsonl` and the session file `/root/.omo/agent/sessions/--srv-lanes-RESUBMIT-V3-builder-gentoo--/2026-12-16T03-30-16-628Z_01a27ce6-97b4-7345-969e-611593b79775.jsonl`, both on aws2. The lines of both commits were written again in this session by Claude Opus 5.5 (transcript: this lane's `out.jsonl` and the session file `2026-12-17T00-19-01-003Z_01a2815d-...jsonl`).
- No code by a Gemini or GPT model is in either commit. The commit before 16 Dec (Gemini 4 Neon and Carbon, `5c2610a`) left no line here.

## qubes-builderv2 companion PR (new)

- Duplicate search: none (NOTES.md, 17 Dec).
- One commit, `241bb76` (tree `c73edfb`): `sequoia-sqv` added to `dockerfiles/fedora.Dockerfile`, `dockerfiles/fedora-mock.Dockerfile` and `dependencies-fedora-qubes-executor.txt`, 3 files, +3. Same file set as marmarek's `3691fd8` ("Install 'hostname' in build container"). The two ansible copies of the list are symlinks to it.
- Tag `[feat:low]`, not `sec`: the image change fixes nothing in builderv2 by itself (plan round 1, blocking point 1). Pacing: our builderv2 #272 is open without a maintainer reply. This PR is what the maintainer-side reply on #15 asked for and what the security fix needs. The judge decides; the item says so.

## Order

#15 trailers: `Fixes QubesOS/qubes-issues#11386`, then `Requires: <builderv2 PR>`, filled in by `fill_links` once that PR is open. Until the images carry `sqv`, a Gentoo build with #15 stops at the stage3 check with "sqv: command not found", before anything is extracted (arm A7). On `main` today, a new Fedora executor container already stops there with "No public key" (arm F1, the qb run on `main`). So the revision doesn't break a build that works today in the stock image.

## Title

`prepare-chroot-base: verify stage3 and Portage with sqv [sec:low]` (commit 2's subject plus the unchanged tag).
