Comment on the issue, DemiMarie, 2026-12-14T17:24:15Z: I think this is both an SELinux labeling but and an error-handling bug.

Comment on PR #3, DemiMarie, 2026-12-14T17:23:45Z: Can you treat “file exists but cannot be read” as an error?  That’s extremely easy in Python.

# SEC-KIND-XFAM-QubesOS-qubes-issues-11396: held (judge JQ-SECKIND-CLOSE, Claude Opus 5.5, 2026-12-14T19:33Z)

- Target: https://github.com/QubesOS/qubes-issues/issues/11396. Nothing public changed: title still `split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [bug:mid]`, body unchanged.
- Reason: in the judge-run council round 8 (prose, artifact = the 22 sections of TEXTS-final.md that were to be posted, byte-identical), Claude Fable 5.2 raised one blocking point on QubesOS/qubes-app-linux-split-ssh#3 and QubesOS/qubes-issues#11396 together:
  > The proof page linked from QubesOS/qubes-app-linux-split-ssh#3 and QubesOS/qubes-issues#11396 denies the grounds these edits add. | Both bodies link `proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md` at `9b40a2fe`. Its line 8 reads "Not a qube-isolation break: the client is already allowed by policy to use the agent." Tracker `main` still has that line. Under `[bug:mid]` it agreed with the item; under `[sec:mid]` and "Security grounds:" it contradicts them one click away, so the edit creates the conflict. Maintainers use that phrasing to rule security out (https://github.com/QubesOS/qubes-core-vchan-xen/pull/34) and ask "what security issue is" when grounds are unclear (https://github.com/QubesOS/qubes-issues/issues/9044). D6 row 9 and D4.1 fail. REWORK.md files this under "Tracker work before or with the edits", yet neither section repoints the permalink, and un
- REWORK.md of SEC-KIND-XFAM already lists the fix ("split-ssh proof README: reword 'Not a qube-isolation break' ... then repoint the proof links of both ... to the new commit"), but the lane did not hold these two edits for it.
- What unblocks it: the tracker README fix published first; then a writer (Fable 5.2, Opus if Fable declines) adds the permalink change to both manifests, one council round on the changed texts, then a judge applies both together (issue and fix keep the same tag).


{
  "id": "SEC-KIND-XFAM-QubesOS-qubes-issues-11396",
  "lane": "SEC-KIND-XFAM",
  "kind": "retitle",
  "supersedes": "JUDGE-QUEUE/items/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11396.json",
  "target": "QubesOS/qubes-issues#11396",
  "target_url": "https://github.com/QubesOS/qubes-issues/issues/11396",
  "old_title": "split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [bug:mid]",
  "new_title": "split-ssh on a Fedora vault loads keys without their .ssh-add-option restrictions [sec:mid]",
  "old_tag": "[bug:mid]",
  "new_tag": "[sec:mid]",
  "insert_after": "Insert as the new first paragraph under \"### Brief summary\", right before its current first paragraph (the paragraph that starts with the `anchor` text).",
  "body_insert": "A compromised client qube with access to the agent can sign with keys held in another qube, the vault, without the restrictions the user set for them. Only qubes-split-ssh setups with `.ssh-add-option` files in a Fedora vault are affected. Reproduced on Qubes OS 4.3.2 with qubes-split-ssh 1.1.0: the client signed with all three restricted keys after a vault boot. One of them signed 47 seconds after the service started, although its lifetime was 30 seconds (QubesOS/qubes-app-linux-split-ssh#3).",
  "apply": true,
  "verdict": "confirmed [sec:mid]",
  "sweep_tag": "[sec:mid]",
  "changes_from_sweep": "Same scoping as the PR text.",
  "proof": "https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9b40a2fe1af5542cf8d406b1f098b27d43bb0c4d/proofs/QubesOS__qubes-app-linux-split-ssh__selinux-option-files/README.md",
  "planned": [
    "/srv/qubes-lab/runs/completion-20261212/SEC-KIND-XFAM/final/QubesOS-qubes-issues-11396.json"
  ],
  "not_before": "",
  "verified_by": "anthropic/claude-opus-5-5 (lane SEC-KIND-XFAM)",
  "notes": "Re-read the live body and its edit history right before the PATCH; match the anchor and every replacement on the raw Markdown body (LF line endings); stop on any mismatch. Title, paragraph and replacements go in one PATCH.",
  "body_replacements": [],
  "anchor": "In a Fedora-based vault, `split-ssh-agent@<agent>.service` l",
  "placement": "top",
  "body_replace_all": []
}
