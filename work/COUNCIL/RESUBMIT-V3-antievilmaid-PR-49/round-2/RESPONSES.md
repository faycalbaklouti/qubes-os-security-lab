# RESPONSES, round 2 (patch), author Claude Opus 5.5

shortstat before this round: 3 files changed, 18 insertions(+), 5 deletions(-) (tree de36175c)
shortstat after this round:  4 files changed, 22 insertions(+), 5 deletions(-) (tree 0ff15432)
The open PR head bb057f9 is 5 files, +23 -6, so the revision is still smaller than what maintainers saw.

## BLOCKING
1. Seal assumes an upgraded unseal. Accepted, fixed in the owner (outcome a: same helper, new caller, no new logic).
   AEM media installed with -F carry their own initramfs, which the package's %post does not regenerate, so the suffix
   cache can come from an older, unpatched unseal. anti-evil-maid-seal now checks the label it builds with validlabel()
   and exits with "Invalid AEM media label". The commit 2 message says why seal needs its own check. Test added to the
   end-to-end run: seal-old-cache.sh writes the suffix an old initramfs would cache for "aem/../../../lib" and runs a
   manual seal on both packages. The growth (+4 lines) is this entry.
2. Verification unfinished. Accepted: the run is in progress (rebuilt harness, signed stock package vs the branch RPM;
   the reverted arm's tree equals main's, 1c50dda5, and its RPM payload is byte-identical to the signed stock package).
   Results and the hardware limits (no TXT/tboot boot, no hardware TPM, no Xen boot) go into FACTS.md and the shape
   round's context. The ready/draft decision on the already-open PR is for the judge (noted in the queue item).

## NON-BLOCKING
- install:160-164 prefix-only "keep old label" branch: out of scope, follow-up tracker note. The branch is unreachable
  (LABEL_SUFFIX is always set at line 66), so changing it would change default-suffix behaviour, which this PR doesn't touch.
- Keep alphabet, library location, error paths: kept.
- Symlink refusal before deletion with message/return 1: kept; the final-component case stays in the proof (tpms-symlink boot).
- Commit 1 wording: accepted ("ShellCheck no longer reports SC2102 for this pattern, so the disable= comment is dropped").
- Commit 2 wording: accepted ("AEM uses the label ... Unseal checked only that the label starts with "aem"").
- Commit 3 wording: accepted ("If the aem directory is a symlink, synctpms() follows it. A manual seal can then replace
  the tpms subdirectory of its target in dom0.").
- Series structure and closing reference: kept. All three commit messages pass style-check with 0 warnings; shape check 0/0.
