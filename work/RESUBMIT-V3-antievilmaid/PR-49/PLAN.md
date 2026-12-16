# PLAN: QubesOS/qubes-antievilmaid#49 rework (code and text)

Author of this plan and of the new code: Claude Opus 5.5 (Fable 5.2 access constrained; this lane started on Opus).

## Problem (two sentences)
AEM uses the filesystem label of the AEM device as a path component in dom0 and in the initramfs, but only checks that it
starts with "aem"; ext4 labels may contain "/", so "aem/../../../lib" makes the seal service mount the stick over /usr/lib
and write secret.fre outside /var/lib/anti-evil-maid, and anti-evil-maid-install renames "$AEM_DIR/$OLD_LABEL" for any old
label (a stick labelled "../qubes" moves /var/lib/qubes away). Separately, synctpms() deletes and rewrites "$mnt/aem/tpms"
through a symlinked "aem" directory on the stick, so a manual anti-evil-maid-seal deletes files in the dom0 directory it points to.

## Why a rewrite
The current head (bb057f9, one commit) was written by Gemini 4 Neon, so every changed line is written again here. It also
duplicates logic: the installer already owns the label rule (LABEL_SUFFIX_CHARS and the case pattern, install:5 and :79,
from b8e51f3 "Decouple external installations from boot partitions", 2015), and the PR adds a second copy as a regex in
anti-evil-maid-lib. It mixes in changes with no demonstrated effect and one unrelated bug.

## Owner note (C1.2)
1. Owner: the label rule belongs in anti-evil-maid-lib (sourced by install, seal and the initramfs unseal); the label enters
   untrusted in anti-evil-maid-unseal (lsblk on the AEM device) and in anti-evil-maid-install (OLD_LABEL from lsblk).
   The symlink state is owned by synctpms(), the one function that deletes and writes on the mounted stick.
2. Existing helper: the installer's LABEL_SUFFIX_CHARS + case pattern (with its shellcheck SC2102 line); moved, not copied.
3. Siblings: seal gets its label from the suffix cache that unseal writes, or from its argument (dom0 admin), so validating
   in unseal covers it; no third check in seal.
4. Places this patch will change: anti-evil-maid-lib (constant + validlabel()), install (-s check calls it; rename requires
   it for OLD_LABEL), unseal (prefix check becomes validlabel), synctpms() (refuse a symlinked aem directory).

## Options
A. Keep everything the PR does, rewritten: label regex, symlink checks in seal and unseal (with find added to the
   initramfs), nosuid,nodev,noexec mounts, and the quoted slot glob fix. Smallest change to what reviewers saw; but
   five changes in one PR, a duplicated rule, a new initramfs dependency, and hardening nothing demonstrated needs.
B. (recommended) Three commits, one theme ("names on the AEM device must not steer dom0 paths"):
   1. "Extract validlabel() function": move LABEL_SUFFIX_CHARS and the installer's case pattern into the library;
      install calls it. No behaviour change.
   2. "Refuse AEM media whose label the installer could not have set": unseal uses validlabel() instead of the prefix
      test; install renames the old secrets directory only for a valid AEM label. Fixes QubesOS/qubes-issues#11382.
   3. "synctpms: don't follow a symlinked aem directory": refuse to sync when "$mnt/aem" is a symlink (rm -rf does not
      follow the last component, so aem/tpms needs no check).
   Dropped: unseal symlink check and find in the initramfs (the initramfs copy is only read by tpmunsealdata(); freshness fails and no
   secret is shown; the seal service then removes the stick's tpms symlink itself), mount options (the reported failures don't establish a need for them), slot glob fix (separate bug,
   goes to a tracker note; non-security submissions are on hold, so it isn't sent as its own PR now).
C. Label check only (commits 1 and 2). Smallest, matches the issue exactly, but leaves the demonstrated symlink deletion
   in dom0 that the PR has claimed to fix since 11 Dec.

## Maintainers' preference, with evidence
- Reuse, not copy: guide section 2 "New code calls these helpers rather than adding parallel ones"; #42 review moved
  TPM-specific code behind common helpers.
- Series of small commits: #43 "Thank you for splitting it into separate commits, it made the review much easier";
  #47 is 13 "Extract ..." commits; #45 intermediate commits may do nothing visible.
- Small initramfs: #46 turned down a new initramfs dependency; #42 asked for size checks. Supports dropping find.
- Boot media is hostile: #11 "Reinsert udevadm trigger/settle against duplicate label attacks". Supports validating
  the label where it enters.
- Error hiding: #47 "The || true will hide other errors too" (we add none).
So B.

## Tests and proof
The repository has no unit tests; CI runs two shellcheck commands, which must pass on every commit. No test commit.
End to end, rebuilt from the earlier harness (Fedora 41 VM set up like dom0 for AEM: LUKS2 root, swtpm TPM 2.0,
two USB sticks): signed stock anti-evil-maid-4.2.1 (identical to main; the branch with its fix commits reverted has
main's tree) vs an RPM built from the new branch. Steps: install on a stick labelled "../qubes"; install -s .b
(valid suffix still accepted) and -s 'a/b' (still refused); normal boot with secret shown and reseal (regression);
boot with label "aem/../../../lib"; manual seal with "aem" a symlink. Not testable here: TXT/tboot, Xen boot,
hardware TPM, booting from the stick.

## Text
Kind stays [bug:mid] (SEC-KIND-XFAM: the stick attacker is outside AEM's threat model; README treats copied or stolen
AEM media as game over unless the user revokes it). Title changes to match the scope, e.g. "Validate AEM media label and refuse a symlinked aem
directory [bug:mid]". Body by prose_writer.py: visible text is what breaks and why this fix (repository median 11-15
visible words, p90 ~70, no folds in human PRs, but our standard needs the bold Testing and verification fold);
testing fold 3-5 sentences plus the decisive before/after lines; full logs on the proof page. Last lines:
"Fixes QubesOS/qubes-issues#11382" and the one-sentence AI disclosure.

## Decision after round 1
Option B. Commit 3 subject: "Don't sync through a symlinked aem directory". Fixes QubesOS/qubes-issues#11382 kept (issue
body trim is a follow-up). Proof adds a reverted-arm payload comparison and regression steps (default suffix, valid and
invalid -s, valid relabel, tpms-symlink boot on both packages). Seal validation not added: its label comes from the
suffix cache written by unseal (now validated) or from root's argument. Body: bold testing fold, then plain trace folds.
