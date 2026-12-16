# PR #49 decision: rewrite

PR: https://github.com/QubesOS/qubes-antievilmaid/pull/49, head bb057f9 (one commit), base main c085d77, no reviews or
comments from maintainers. Title [bug:mid] (kind confirmed by SEC-KIND-XFAM, 14 Dec: stays bug).

## Why rewrite, not keep
- Provenance: RESUBMIT-ATTRIB/attribution.json (DEEP-ATTRIB) names Gemini 4 Neon as the author of commit 934af7ec77/bb057f9
  and of the original body. Gemini code is not submitted, so every changed line is written again in this lane by
  Claude Opus 5.5 (this session, lane RESUBMIT-V3-antievilmaid on aws2, transcript /srv/lanes/RESUBMIT-V3-antievilmaid/out.jsonl).
  No code from any earlier lane is reused.
- Duplication (C3.7): the old head added a second copy of the label rule (a regex in anti-evil-maid-lib) next to the
  installer's own LABEL_SUFFIX_CHARS + case pattern. The rewrite moves the installer's rule into the library and calls it.
  "label rule": 1 place on base, 1 on head (old PR head: 2).
- Scope (C1.6, C3.3): the old head also mounted the media nosuid,nodev,noexec, added a symlink scan with find to the
  initramfs, and fixed the quoted freshness-slot glob. The first two have no demonstrated effect (the initramfs copy is
  only read by tpmunsealdata(); nothing on the media is executed or used as a device node), and a new initramfs tool
  goes against #46. The slot glob is a separate bug: tracker note SLOT-GLOB-NOTE.md, not in this PR.

## Owner note
1. Owner: the label rule in anti-evil-maid-lib (validlabel()); the label enters untrusted in anti-evil-maid-unseal
   (lsblk of the AEM media) and anti-evil-maid-install (OLD_LABEL); anti-evil-maid-seal rebuilds it from the cached
   suffix, which an older initramfs on the media may have written (round 2, point 1). The symlink state is owned by
   synctpms(), the one function that deletes and writes on the mounted media.
2. Existing helper reused: the installer's LABEL_SUFFIX_CHARS + case pattern, moved.
3. Siblings: install -s, unseal, seal and the install rename all call validlabel().
4. Places changed: anti-evil-maid-lib (constant, validlabel(), synctpms()), install (2 lines), unseal (1), seal (4).

## Commits (tests: the repository has none; CI shellcheck passes on each commit with shellcheck 0.11.0)
1. Extract validlabel() function (no behaviour change)
2. Refuse AEM media labels the installer could not have set (unseal, seal, install rename; Fixes QubesOS/qubes-issues#11382)
3. Don't sync through a symlinked aem directory (synctpms())

## Size
git diff --shortstat main..: old head 5 files, +23 -6; new head 4 files, +22 -5.

## Follow-ups (tracker, not this PR)
- SLOT-GLOB-NOTE.md: assignslottosuffix() quotes its glob, so every new AEM media gets freshness slot 0.
- install:160-164 "keep old label unless overridden explicitly" never fires (LABEL_SUFFIX is always set at line 66).
- Issue #11382's Expected section lists mount options and symlink rules beyond what the issue reports; trim it.
