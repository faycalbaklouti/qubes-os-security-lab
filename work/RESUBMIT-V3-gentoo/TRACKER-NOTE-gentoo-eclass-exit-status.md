# Tracker note (untested lead): the Gentoo overlay's tag check ignores git verify-tag's exit status

Repository: QubesOS/qubes-gentoo, `eclass/qubes.eclass`, function `qubes_verify_sources_git()`. Present on `release4.2` at `b166e17`, and unchanged by the 16 Dec revision of QubesOS/qubes-gentoo#41.

The check is:

    git verify-tag --raw "$tag" 2>&1 | grep -q '^\[GNUPG:\] TRUST_\(FULLY\|ULTIMATE\)'

A pipeline's status is its last command's, so the tag passes whenever GnuPG prints a `TRUST_FULLY` or `TRUST_ULTIMATE` line, even if `git verify-tag` itself fails.

Open question, not tested: is there a signature state where GnuPG prints such a trust line and git still treats the signature as not good? The candidates are a signature by an expired key (`EXPKEYSIG`) or a revoked key (`REVKEYSIG`). An expired key's old signatures are still genuine Qubes signatures, so that case alone would be no security issue. A revoked key accepted after a key compromise would be one.

To test it: create a throwaway key, give it ultimate ownertrust, sign a tag, then expire or revoke the key. Compare `git verify-tag`'s exit status with the grep result for each state, on GnuPG 2.2 (the 2023 template) and 2.5 (current stage3). Only a demonstrated acceptance of a revoked key's signature would make this a security item.

Origin: GPT 6.3 Astra raised it in council round 1 of RESUBMIT-V3-gentoo-PR-41 (16 Dec). It was kept out of the PR because it is pre-existing and untested (qubes-code-quality C3.8 (c)).
