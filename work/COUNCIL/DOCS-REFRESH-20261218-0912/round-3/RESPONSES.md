# DOCS-REFRESH-20261218-0912, round 3: responses

Critic: GPT 6.3 Astra (cut and reader). Result: clean, 0 open reader points. This is the last allowed round, so no edit follows it: `docs.patch` is byte for byte the artifact of this round (sha256 prefix `abc40e686beea284`). `git diff --shortstat` before and after: 42 files changed, 245 insertions(+), 106 deletions(-).

## Cuts (none applied: last round)

| # | Cut | Outcome |
|---|---|---|
| 1 | "It was filed on 12 December with a link to the patch." | Rejected: last round; same meaning, and "as an issue" sets it apart from the pull request that follows. |
| 2 | "... on 17 December 2026. No reply yet." (advisory 79) | Rejected: last round; the fragment would follow a sentence whose subject the next sentence's "It" needs. |
| 3 | "The report went there on 17 December 2026. No reply yet." (advisory 10) | Rejected: last round; "there" would point back over a sentence about SECURITY.md, and the fragment adds nothing. |
| 4 | "... open the clone's firewall on the lead's net qube." | Rejected: last round; two possessives in one sentence (W12), and the row is unchanged text of the earlier table. |
| 5 | "... so sops can decrypt but no longer encrypt through it" | Rejected: last round; same facts, and "through the wrapper" names the path that changed. |
| 6 | Reorder the test-result sentence of WORKAROUNDS 25.3 | Rejected: last round; same facts. |
| 7 | Delete "The fwupd fix went out as the pull request fwupd/fwupd#11617 on 17 December 2026." | Rejected: the sentence replaces "so this audit sent nothing new", which is wrong now, and it is the only place in the intro that says where the fwupd finding went. |

## Reader

| Answer | Outcome |
|---|---|
| 1 to 4 | Summaries; they match the patch. |
| 5, the QSB-132 check and a separate GUI domain | The check follows the bulletin and advisory 08, which say the same: QSB-132 lists only dom0 and a restart of the user session. Whether a separate GUI domain needs 4.3.21 in its template is not stated by the bulletin. No change in this round; recorded as a follow-up in SUMMARY.md. |
| 5, which behavior to expect from the new HVM fix | The README row describes the first, tested fix and now says that marmarek asked for another one "instead of this one"; WORKAROUNDS gives the result of the new fix (the running HVM switches). The README row could say that in words too; recorded as a follow-up, because no edit may follow this round. |
| 5, "almost nobody uses it" for qubes-salt-config | It is the reason the priority judge gave for the low rating (PRIORITY-qubes-salt-config/VERDICT.md, carried from the DOCS-UPSTREAM-STATUS-20261217-1430 hunk). No change. |
| 6, skimmed sentences | Kept: each records what was sent or added, the audited qubes-mcp version, or the evidence tier of the EXP-U36 verdicts. |
| 7, no Testing and verification section | Not applicable: tracker pages. The AMD and HVM records are linked from the changed rows. |
