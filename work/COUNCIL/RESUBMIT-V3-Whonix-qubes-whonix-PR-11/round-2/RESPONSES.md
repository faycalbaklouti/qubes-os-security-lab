# Round 2 (patch) responses, author Claude Opus 5.5

shortstat against master before this round: 1 file changed, 40 insertions(+), 2 deletions(-). After: the same (only the commit message changed; tree 6efcc31f unchanged).

## BLOCKING

1. Evidence covers only the patched harness. Fixed in the record, no code change: `work/PR-11/edge/base-revert-harness.log` holds the same harness on base and on the reverted fix (both 3 passed, 6 failed: leaf symlink, FIFO rc=124, symlinked parent to a root file, hard link, another account's file, non-UTF-8 root file). The head run is 10 passed, 0 failed. The live Whonix-Workstation 18 boot runs (base, head, revert, plus the normal-use run on head that checks `~/.xchat2/xchat.conf` and the non-home `/etc/resolv.conf`) are running on the lab now and go to the shape round as context and onto the proof page.
2. Commit overstates when the target is rewritten. Fixed: "Root then rewrites the target of that symlink if it contains one of the replaced IP addresses."

## NON-BLOCKING

1. Keep the shared opener. Kept.
2. Descriptor check before truncation costs lines. Kept; reason recorded in the commit ("Truncate only after these checks, so a refused file is left as it was"). 38 non-test lines changed, above the C3.1 threshold of 30: the checks must run on the opened descriptor, because a check on the path name can be raced by the user swapping the file between the check and the open. The old head was 50 lines.
3. Leaf symlink vs symlinked parent. Fixed in the commit: "A symlinked parent directory still works when it leads to the user's own file."
4. Non-home regression. Covered by the live normal-use run (`/etc/resolv.conf` nameserver updated on head); the harness's base/head comparison also keeps the non-home paths (`/etc/resolv.conf` is in the list but absent in the container, so only the live run covers it).
5. Write-side refusal. The in-process descriptor check opens the FIFO and the hard link for writing (`"w"`) and both are refused, with no descriptor left open. A refused write in the full script needs the file to change between read and write; not reproduced, no new branch (C3.8 d).
6-9. Commit wording. Accepted in substance: present tense throughout, the FIFO sentence names "either file", "a regular file with the same owner as the home directory". The suggested lead ("redirect a root process through a symlink") is rejected for the commit: commit bodies in this repository explain what the code does; the first sentence now says what runs where.
10. Subject. Kept `replace-ips: open /home config paths with O_NOFOLLOW` (same as the open PR and its title; reasons in round 1 response 3).
11. Norms are Qubes, not Whonix. Agreed; no Whonix preference is claimed.
