## Style-check and render warnings, answered

The checker ran on each page without its protected models section (`checkpage.sh` strips it; the full-page FAIL counts with
the section included are in `checks/checkall-final.txt`).

- W11 identifier density: the remaining warnings are sentences that carry exact commands, versions, package names, test
  names, file names and log strings. The brief keeps those exactly, and most of them moved out of tables so the tables fit a
  phone. Sentences that could say the same in words were rewritten in the rounds (for example the 11379 test names became a
  list, and the 11391 and sys-gui-gpu tables use short words with the exact values below them).
- FAIL "lab qube name" on 5554 (3 hits) and search-prohibit-start (2 hits): all five are inside verbatim fenced blocks that
  are byte-identical to the base page (`e2e-u14-hvm` in the logged lines). The brief exempts verbatim blocks. Prose on those
  pages no longer names the qube.
- FAIL "model-name", "internal: orchestrator" and the disclosure FAIL on the full pages of 11391, btrfs, linux-utils 156 and
  fw-apply-ok: inside the protected "Models used for each step" sections, which stay byte for byte.
- render --check, linux-utils 156: "table row is 632 characters long", the review row of the protected models section.
