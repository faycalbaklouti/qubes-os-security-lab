# RESPONSES, round 1 (plan), author Claude Opus 5.5

## BLOCKING
1. Kind [bug:mid] and the README quote. Accepted for the wording, rejected for a re-judge in this lane. The kind was
   decided by the cross-family check SEC-KIND-XFAM on 14 Dec ("needs evidence, stays [bug:mid]"): the shown attacker
   relabels or rewrites the user's AEM stick; the README says copied or stolen AEM media is game over unless the user
   revokes it, and nothing here shows an attacker who has the laptop but not the stick. No new evidence since, so the tag
   stays and matches issue #11382 ([bug:mid]) as D4.1a asks. PLAN.md now quotes the README with the revocation clause.
2. "unseal already stops". Accepted: the wording was wrong. unseal creates /run/anti-evil-maid before the freshness check,
   so the seal service runs after "Freshness token unsealing failed!". Why the unseal check still goes: (a) the copy in the
   initramfs is only read (tpmunsealdata() in anti-evil-maid-lib-tpm2 reads key.pcrs, key.priv, key.pub; its context is
   mktemp, its output /tmp), so a symlinked tpms only makes the reads fail and no secret is shown; (b) the seal service
   reads dom0's own /var/lib/tpms and, on the stick, rm -rf removes the tpms symlink itself before writing a directory.
   The new run keeps the tpms-symlink boot on both packages to show this (same result on stock and branch, nothing
   written outside the stick).
3. Fixes vs Related. Rejected with reason: the problem the issue reports (title, Brief summary, Actual behavior) is the
   label traversal, which commit 2 fixes; the Expected list and "Also fixes the slot glob bug" are suggestions from our own
   earlier text. Trimming the issue body is its own item (follow-up in SUMMARY.md), not folded into this PR. Keep "Fixes".
4. Verification tier. Accepted in part. Added: RPM built from the spec for fc41 (the r4.3 dom0 base); the reverted arm
   (branch with the fix commits reverted) has main's tree, and its RPM payload is compared with the signed stock package;
   regression steps for the default suffix, a valid -s suffix, an invalid one, a valid relabel that must still move the
   secrets, and seal and unseal across reboots. Not possible: an AEM boot with TXT. The only TPM hosts we have (two
   bare-metal Qubes 4.3.2 machines, TPM 2.0) are shared lab hosts without a USB stick; taking TPM ownership and switching
   their boot to tboot remotely risks the host, and the changed code touches no TPM or TXT path. The PR is already open
   (not draft) with the same untested list; the item notes ask the judge to decide on draft.
5. Folds. Accepted: bold Testing and verification fold first, then plain folds for before, after and regression/CI.

## NON-BLOCKING
- Provenance: accepted; nothing about the earlier author or rewrite goes into commits or visible text.
- Shared rule: accepted; the SC2102 annotation is not needed (shellcheck 0.11.0, CI's version, passes main and the branch
  without it), so it is dropped.
- Seal assumption: accepted; recorded in PLAN.md (seal's label comes from the cache unseal writes, or from root's argument).
- Commit structure: accepted. Prefix: rejected "-seal:" since the change is in anti-evil-maid-lib's synctpms(), used by
  seal and install; recent history is unprefixed imperative (guide section 5), so "Don't sync through a symlinked aem directory".
- Hardening wording: accepted ("the reported failures don't establish a need for new mount options").
- Slot glob: accepted, kept out; tracker note.
- Regression coverage: accepted (see 4).
- Opening and title: accepted for the body and title.
- Prose targets: accepted; no numeric targets passed to the writer.
