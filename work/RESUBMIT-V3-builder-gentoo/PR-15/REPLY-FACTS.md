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
