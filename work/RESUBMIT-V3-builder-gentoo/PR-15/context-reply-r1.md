# Context for the reply round on QubesOS/qubes-builder-gentoo#15

The reply is posted as a top-level comment right after the branch is force-pushed to the revision (one commit, diff below). The round is cut-only: cut what the reader would not miss; restore nothing.

## The thread so far (verbatim)

=== COMMENT DemiMarie 2026-12-14T16:53:26Z https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7706838373 ===
Should Sequoia be used instead?
=== COMMENT faycalbaklouti 2026-12-14T19:20:12Z https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7711027794 ===
Yes, I think it should. Gentoo publishes a detached signature next to the stage3 tarball, so the script can verify the tarball itself, rely on the exit status and drop the `.DIGESTS` parsing. `gpg --verify` can do that as well and needs no new package. But `keys/gentoo-release.asc.20200704` holds a copy of the release key that expired on 2022-01-01, and `gpg` only prints a note and still exits 0. In [my test](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/32f9e19e33e29ddfcbb71f709588856293f0bab7/proofs/QubesOS__qubes-builder-gentoo__15-sequoia/README.md) `sqv` 1.3.0 rejected the stage3 and Portage signatures with that key file and accepted both with the current Gentoo keys. So the switch needs current copies of the same keys and `sequoia-sqv` in the executor package lists of qubes-builderv2. That package is missing from the [Qubes executor list](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dependencies-fedora-qubes-executor.txt) and the [Fedora Dockerfile](https://github.com/QubesOS/qubes-builderv2/blob/12fc331b832e7384ceeba902a2af6978464857cc/dockerfiles/fedora.Dockerfile).

Should I switch the stage3 and Portage checks in this PR to `sqv`, update the key file and send the qubes-builderv2 change as a separate PR that this one requires? Or would you rather keep `gpg` and only move the stage3 check to the detached signature?

Written with AI assistance (verification runs and reply by Claude Fable 5.2, reviewed by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5).


## Facts given to the writer

# Facts for the reply on QubesOS/qubes-builder-gentoo#15

Thread so far:
- DemiMarie, 14 Dec 2026 16:53 UTC: "Should Sequoia be used instead?"
- Our answer, 14 Dec 19:20 UTC: yes, Gentoo publishes a detached signature next to the stage3, so the script can verify the tarball itself and drop the `.DIGESTS` parsing. A switch to `sqv` needs current copies of the Gentoo keys and `sequoia-sqv` in the qubes-builderv2 executor package lists. It asked her to choose: switch both checks to `sqv`, or keep gpg and only move the stage3 check to the detached signature. She hasn't answered.

What changed with this revision (the branch is force-pushed):
- The stage3 is now verified against Gentoo's detached signature with gpg, the same way the script checks the Portage snapshot. The `.DIGESTS` parsing is gone. Nothing changes outside this repository.
- The PR is down to that one change. The HTTPS default, the refusal of `GENTOO_MIRROR` without a key and the Portage snapshot regex are no longer in it.

What wasn't done, and why:
- No switch to `sqv` in this PR. It would need current Gentoo keys in `keys/` and `sequoia-sqv` in the qubes-builderv2 executor images, which is a change in another repository.

Tone: one factual update in reply to her question, no new question to her (our earlier comment already asked), no offer. Two or three sentences.

## The revision (commit message and diff)

~~~diff
prepare-chroot-base: verify the stage3 detached signature

Anyone who can change the plain-HTTP download could make the build
extract a stage3 tarball of their own as root. The stage3 check
verified the signature of the clearsigned .DIGESTS file, but then took
SHA512 lines from the whole file, so a hash line appended after the
signature was trusted.

Verify the tarball against the detached signature that Gentoo
publishes next to it, as the script already does for the Portage
snapshot. Pass both files with their full path. The file name comes
from the stage3 list, which isn't verified, and gpg would read a name
starting with a dash as an option.

Fixes QubesOS/qubes-issues#11386

diff --git a/prepare-chroot-base b/prepare-chroot-base
index c724d33..4832daa 100755
--- a/prepare-chroot-base
+++ b/prepare-chroot-base
@@ -44,19 +44,13 @@ if ! [ -f "${INSTALLDIR}/etc/.prepared_base" ]; then
 
         # Download the stage3
         echo "  --> Downloading Gentoo $DISTRO stage3..."
-        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.DIGESTS}
+        wget -q -N -P "${STAGE_DIR}" "${STAGE_URL}"{,.asc}
 
         echo "  --> Verifying Gentoo $DISTRO stage3..."
-        pushd "$STAGE_DIR" || exit 1
-        if ! gpg $GPG_OPTS --verify "$STAGE_FILE.DIGESTS"; then
+        if ! gpg $GPG_OPTS --verify "${STAGE_DIR}/${STAGE_FILE}.asc" "${STAGE_DIR}/${STAGE_FILE}"; then
             echo "    --> Wrong signature for $STAGE_FILE"
             exit 1
         fi
-        if ! awk '/SHA512 HASH/{getline;print}' "$STAGE_FILE.DIGESTS" | sed '/CONTENTS/d' | sha512sum -c; then
-            echo "    --> Wrong checksum for $STAGE_FILE"
-            exit 1
-        fi
-        popd
 
         # Extract the stage3
         echo "  --> Extracting Gentoo $DISTRO stage3..."
~~~
