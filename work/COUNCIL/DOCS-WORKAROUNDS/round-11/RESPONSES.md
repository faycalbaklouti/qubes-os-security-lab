# Round 11 (15 December 2026, 22:38 UTC): responses

## What happened in this round

`council.py` ran GPT 6.3 Astra (170 s, 6 blocking and 12 non-blocking points) and Gemini 4 Neon (432 s, no blocking and 8 non-blocking points, "ready after the non-blocking changes"). Gemini 4 Carbon reached the 900-second limit without an answer. The round is blocking: two valid critiques from two families, 6 blocking points, all from GPT. Every point is answered below.

The answers and revisions were written by Claude Opus 5.5 (writer gate of 21:10:56 UTC, rule of 15 December). `git diff --shortstat` against the round-11 input: page 22 insertions and 22 deletions, record unchanged. The page diff against the tracker base stays at 1743 insertions and 486 deletions, because every change replaced text within existing lines. `check.py`: all 85 original blocks unchanged and in their sections, 38 new blocks, no link target dropped, no anchor unresolved, 71 old inline strings gone, as before this round. `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line). `render_md.py --check`: 0 errors. Tables at 390 px: none scrolls sideways.

The table of round 10 was not an exact inventory, as GPT says: it merged blocks, counted "29" without a rule, and left out the `blocked` fallbacks of section 8 and the inline listing of 18.8. Here is the inventory by the critic's definition, for the page as it is now: every fenced block with `2>/dev/null`, `grep -s`, `|| true` or `|| echo`, and the two inline commands with such a part. The bind-mount checks of section 20 hide nothing; their `wc -l` and `find` are covered by the notes of round 9.

| Line | Section | What hides or falls back | What the page says beside it |
|---|---|---|---|
| 115 | 0A Workaround | `2>/dev/null \|\| true` on the old value | compare the new line with the written-down one |
| 416 | 2 | `2>/dev/null`, `\|\| echo "default (allow)"`, `\|\| true` | a qube whose read fails is left out |
| 505 | 3 | `2>/dev/null \|\| true` in checks 2 and 3 | run the reads of both checks on their own, for each qube |
| 581 | 3 Verify | as check 2 | the same, for each restored qube |
| 632 | 4 | `2>/dev/null` on `template` and `auto_cleanup` | an empty `auto_cleanup` means a failed read |
| 718 | 5 | `2>/dev/null \|\| echo` on check 1 | exit status 1 or 2 |
| 833 | 7 Workaround | `2>/dev/null \|\| true` on the deletes | Verify, with the unhidden listing |
| 854 | 7 Verify | `2>/dev/null \|\| true` | the unhidden listing and its summary line, both directions |
| 894 | 8 Step 1 | `\|\| echo blocked` | `blocked` means only that the request failed; Terminal 1 decides |
| 923 (inline) | 8 Layer 1 | `\|\| echo 'not set'`, errors shown | fix an error first |
| 1163 | 10.1 | `2>/dev/null` on two reads | which read leaves a template out, and the empty `max=` |
| 1277 | 11 | `2>/dev/null` on the old policy file | run `cat` again; an unreadable file leaves the check inconclusive |
| 1296 | 11 | `2>/dev/null` on both GnuPG reads | run both reads on their own first |
| 1591 | 16.2 | `2>/dev/null` on `ls` | a missing directory is left out; run `ls` on it |
| 1644 | 17.1 | `2>/dev/null` | a qube whose read fails is left out |
| 1716 | 17.3 | `2>/dev/null` and `grep -ls` | both blocks as root |
| 1722 | 17.3 | `\|\| echo 'AFFECTED ...'` | a read error also prints `AFFECTED`; act only without one |
| 1752 | 17.4 | `2>/dev/null` | an empty value can mean a failed read |
| 1809 | 18.1 | `2>/dev/null` | a qube whose read fails is left out |
| 1852 | 18.2 | `2>/dev/null \|\| echo 'not set ...'`; the global line shows its errors | confirm each `not set` without the fallback, with exit status 1 |
| 1924 | 18.3 | `2>/dev/null` | notes under Am I affected? and Verify, with exit status 1 |
| 1961 | 18.4 | `2>/dev/null` | run both listings again, with the summary line |
| 1972 | 18.4 Workaround | `\|\| true`, `2>/dev/null \|\| true` | its Verify runs the check again |
| 2044 | 18.7 | `2>/dev/null` | no output also when the files are missing or unreadable |
| 2070 (inline) | 18.8 | `2>/dev/null` on `ls` | points to 16.2 |
| 2104 | 19 | `2>/dev/null` | no output means the directory is missing or unreadable |
| 2163 | 20 Workaround | `2>/dev/null \|\| true` | its Verify checks the result |
| 2373 | 22 | `2>/dev/null` | run as root; no output means no cache or a failed read |
| 2429 | 23.2 | `2>/dev/null \|\| echo 'not set'` | your template names; confirm `not set` with exit status 1 |
| 2506 | 24.1 | `2>/dev/null \|\| echo -` | a `-` can mean a failed read |

## GPT 6.3 Astra

### Blocking

1. "For one qube", and check 3. Accepted. The introduction now reads "run the command on its own, without `2>/dev/null` and without the part after `||`, for each qube or file whose result you rely on." Section 3: "run the reads of check 2 on their own for each restored qube, `qvm-tags <vm> list` and `qvm-features <vm> tag-created-vm-with`. For check 3, run `qvm-prefs <vm> ip` for each qube whose address you compare." Its Verify: "for each restored qube".
2. Section 8 and a named-disposable VPN qube. Accepted. Layer 2: "The directory `/rw/config` keeps the file across restarts. A named disposable loses it at shutdown, so for a named-disposable `sys-vpn` use [21.2] instead." The overview: "That form needs no template edit, unless `custom-persist` is enabled in the VPN qube or the VPN qube is a named disposable. For a named-disposable VPN qube, use 21.2 in any case, because it says where the file goes then." The introduction of section 21 says the same. Source: `qubes/vm/dispvm.py` (`sources-round-10.md`).
3. Section 11, an unreadable old policy file. Accepted: "No output means that no line in either `policy.d` directory starts with `qubes.Gpg`, and that the old policy file printed nothing. The `cat` hides its errors, so run it again without `2>/dev/null` if it printed nothing. A missing or empty file adds no rule, and a file that dom0 can't read leaves the check inconclusive." The round-10 table row is corrected above.
4. 18.2, the global line. Accepted: "The global line shows its errors, but it prints its fallback after an error as well. So before you change anything, confirm each "not set" without the fallback. For the global line, run `qvm-features dom0 gui-default-override-redirect`, and for a qube `qvm-features <qube> gui-override-redirect`. If the feature isn't set, each prints nothing and no error and exits with status 1. Keep only results without an error for the Undo part."
5. 18.3, a feature set to an empty value. Accepted: "It hides error messages, and a feature set to an empty value prints nothing too. So run `qvm-features <qube> <feature>` on its own for each feature you removed. It should print nothing and no error, and `echo $?` right after it should show 1." The same exit status is now named in 18.2 and 23.2 (`qvm_features.py` lines 82 to 87, `sources-round-11.md`).
6. 23.2 Verify. Accepted, from the source and the undo run: "In `anon-whonix`, run `qubesdb-read /qubes-timezone`. It should now print `Failed to read /qubes-timezone` and exit with status 2, which means that the entry doesn't exist, as in our test. The check is inconclusive after any other error, such as `Failed connect to local daemon` with status 1." (`client/qubesdb-cmd.c` and `run.log` lines 543 to 545, `sources-round-11.md`.)

### Non-blocking

1. The inventory. Corrected above; it stays out of the public page, as the critic says.
2. Section 8, `blocked`. Fixed: "That means only that the request failed, not why. Terminal 1 is the ground truth."
3. 10.1, the two reads. Fixed: "If the read of its waiting list fails, a template is left out, and if its maximum can't be read, the line shows an empty `max=`."
4. 16.2 and 18.8. Fixed: 16.2 says "It hides its errors, so a directory that doesn't exist or can't be read is left out. If a directory is missing from the listing, run `ls` on it without `2>/dev/null` to see why." 18.8 points to 16.2.
5. 21.1 and 21.2, which directory reaches which qube, and the order. Fixed in both: "In a template, a file in `/etc/qubes/qubes-firewall.d/` reaches every qube based on it that runs `qubes-firewall`. In a disposable template, a file in `/rw` reaches each of its disposables that runs that service, unless `custom-persist` is enabled there." 21.2's Layer 2 now starts with "First choose where the file goes", then names the three places, and only then says which qube to start.
6. 23.2, the names. Fixed: "use those in the check, the Workaround and the Undo commands."
7. 0D, line 220. Fixed: "We only checked that they apply to copies of the source, and didn't build or boot them." 0E, line 300, had the same old wording (Neon's point 5) and now reads the same way.
8. The introduction. The last sentence of the new paragraph is cut, and its anchor too, since nothing links to it. Line 3 is kept: it tells a reader who arrives from a link which parts to expect, in which order, and that a missing part doesn't apply to that section. The headings alone don't say the last.
9. 21.2, the consequence. Fixed: "That would also block traffic from the qubes behind it."
10. to 13. The earlier corrections, the structure, the record and the mechanical checks: kept, as the critic asks.

### Choice

As the critic chose. The per-qube file stays the form for an ordinary app qube, and the disposable-template steps are the form for a named disposable, in 8, 21.1 and 21.2.

## Gemini 4 Neon

### Non-blocking

1. Section 8 and section 21, the named-disposable exception. Fixed, as GPT's blocking point 2.
2. Section 3, check 3. Fixed, as GPT's blocking point 1.
3. 18.2, the global fallback and the Undo wording. Fixed, as GPT's blocking point 4. The sentence no longer says "set it back"; it says what to keep for the Undo part.
4. 11 and 18.7, unreadable files. Fixed. 18.7 now reads: "The block hides error messages, so it also prints nothing if neither file exists in that qube or can be read."
5. 0E, line 300. Fixed, as GPT's point 7.
6. 21.2, the order of Layer 2. Fixed, as GPT's point 5.
7. 18.4, the summary line. Fixed: "Each then also prints a summary such as `conntrack v1.4.9 (conntrack-tools): 0 flow entries have been shown.`, which is not an error."
8. The introduction, "for one qube", and the unused anchor. Fixed, as GPT's blocking point 1 and point 8.

## Gemini 4 Carbon

No answer: timeout at 900 s.
