# Round 10 (15 December 2026, 22:07 UTC): responses

## What happened in this round

`council.py` ran GPT 6.3 Astra (235 s, 5 blocking and 11 non-blocking points), Gemini 4 Neon (408 s, no blocking and 6 non-blocking points, "ready after the non-blocking changes") and Gemini 4 Carbon (580 s, no blocking and 9 non-blocking points, "ready after the non-blocking changes"). The round is blocking, with 5 points, all from GPT. Every point is answered below.

The answers and revisions were written by Claude Opus 5.5 (writer gate of 21:10:56 UTC, rule of 15 December). `git diff --shortstat` against the round-10 input: page 55 insertions and 37 deletions, record unchanged. The page diff against the tracker base went from 1726 insertions and 487 deletions to 1743 and 486. `check.py`: all 85 original blocks unchanged and in their sections, 38 new blocks, no link target dropped, no anchor unresolved, 71 old inline strings gone (one fewer: `$?` is back). `style-check`: 0 FAIL, 1 WARN (S6 on the `Models used:` line). `render_md.py --check`: 0 errors. Tables at 390 px: none scrolls sideways.

GPT's points 1 and 2 are the same class as in round 9: a block that hides errors, where a failed read gives a value that looks clean, or a value that the Undo part acts on. Round 9 had added notes only where an *empty* result could be faked, so the fallbacks such as `not set`, `-` and the message of section 5 were still open. This time every one of the 29 blocks that hide errors or print a fallback was checked, and each place where a failed read can look clean, or can be saved for the Undo part, has a note beside it. The introduction says how to check a single command, and has the anchor `#checks-that-hide-errors`.

| Section | Block | What a failed read gives | On the page now |
|---|---|---|---|
| 0A | the `kernelopts` loop | the old value is dropped | compare the new line with the one written down, and the command that sets the whole value again |
| 2 | the dom0 default and the loop | `default (allow)`, which reads as exposed; a qube left out | note: a qube whose read fails is left out |
| 3, Am I affected? | checks 2 and 3 | a qube left out | note, and the two reads to check for one restored qube |
| 3, Verify | the loop | a qube left out | note |
| 4 | the `template` and `auto_cleanup` reads | an empty field; the finding itself tests the file | note: an empty `auto_cleanup` means a failed read |
| 5 | check 1 | the message `No expire rules stored on disk` | note: exit status 1 means no rule, 2 an error |
| 7 | the `conntrack` lines | an empty list | round 8 note, with both directions |
| 8 | `qvm-features sys-vpn ipv6 \|\| echo 'not set'` (errors shown) | `not set` after an error | note: fix the error first |
| 10.1 | the loop | a template left out | note |
| 11 | the old policy file | nothing, the normal case | the text says what no output means |
| 11 | the GnuPG check | no output | round 9 check, now with `--with-colons` |
| 16.2 | `ls` of two directories | nothing for a directory that doesn't exist | no note: a missing directory means no profile there, and the `grep` shows its errors |
| 17.1 | the `qvm-pci` loop | a qube left out | note |
| 17.3 | the PAM list (`grep -ls`) and the key check | a PAM file left out; `AFFECTED` | both blocks as root, and PAM changes only without a read error |
| 17.4 | the `default_dispvm` loop | an empty value | note |
| 18.1 | the `virt_mode` loop | a qube left out | note |
| 18.2 | the loop | `not set` | note: check the qube on its own, and the `grep` line of Verify |
| 18.3 | the loop | a qube left out, an empty feature | notes under Am I affected? and Verify |
| 18.4 | the two listings | an empty result | note: run both again without `2>/dev/null` |
| 18.4 | the Workaround | nothing | its Verify runs the check again |
| 18.7 | `grep` on two files | no output if neither exists | note |
| 19 | `stat` | no output | note |
| 20, Am I affected? and Verify | the bind mount, `find`, `wc -l` | an empty list, a count of 0 | notes, and `umount` whenever the mount worked |
| 20, Workaround | `gpgconf`, `chattr`, `shred` | nothing | its Verify checks the result |
| 22 | `head` on the Wyng cache | no output | run as root; note |
| 23.2 | the template loop | `not set` | note: use your template names, check one on its own |
| 24.1 | `qubesdb-read` | `-` | note |

## GPT 6.3 Astra

### Blocking

1. 18.2, 8 and 23.2, a failed read prints `not set`. Accepted. 18.2 has a new paragraph: "The loop hides error messages, and a read that fails prints "not set" too. So before you rely on a "not set" line, or set it back in the Undo part, run `qvm-features <qube> gui-override-redirect` for that qube. It prints nothing and no error if the feature isn't set. For a running qube, the `grep` line of the Verify part shows the value that its GUI daemon uses." (`qubesadmin/tools/qvm_features.py` lines 82 to 89: an unset feature returns 1 without a message, any other error prints one.) 8: "If it prints an error as well, fix that first, because `not set` then says nothing about the feature." 23.2: "If your Whonix templates have other names, use those in the loop. The block hides error messages, so a wrong name or a failed read prints `not set` too. ... Before you note a `not set`, run `qvm-features <template> anon-timezone` on its own: it prints nothing and no error if the feature isn't set."
2. 3, 5 and 18.3, more clean results. Accepted, and the whole class is now covered (table above). Section 3: "Checks 2 and 3 hide error messages, so a qube whose read fails is left out. Before you rely on an empty result, run `qvm-tags <vm> list` and `qvm-features <vm> tag-created-vm-with` once for a restored qube. Neither should print an error." Its Verify: "The loop hides error messages like check 2, so first make sure in the same way that its reads work." Section 5: "Check 1 lists the stored rules that have an end time. It prints its message when there are none, and also when `grep` fails, for example because it can't read the files. To tell the two apart, run the `grep` line once without `2>/dev/null` and the part after it. Then `echo $?` shows its exit status: 1 means that no such rule is stored, and 2 means an error." 18.3 Verify: "It hides error messages, so an empty value counts only if `qvm-features <qube> <feature>` prints no error for that qube."
3. 0A, `modprobe.d`. Accepted. "It may also work with a kernel of the qube's own distribution, if that distribution loads `xen-netback` as a module with `modprobe`." The paragraph keeps "which nobody tested", and the record lists the variant as not run. New: "The file then applies to every net qube based on that template" and, after the block, "Shut that template down before you restart the net qubes."
4. 21.2, the mode and named disposables. Accepted. Layer 2 now reads: "If the VPN qube is a named disposable, start its disposable template instead and do these steps there, as in 21.1. ... Then, as root, copy the file to `/rw/config/qubes-firewall.d/50-vpn-fail-closed` and make it executable with `chmod 0755`. If `custom-persist` is enabled, put the file into `/etc/qubes/qubes-firewall.d/` of the template instead, with the same mode." A new paragraph gives the reach: "In a template or a disposable template, the file reaches every qube based on it that runs `qubes-firewall`, such as a `sys-firewall` based on the same one. It would then block the forwarding of the clients of that qube too." The introduction, the restart sentence and the Undo name the disposable template, and the untested scope now reads "The test didn't cover the template and disposable-template variants, or putting back rules of your own." 21.1 has the same reach sentence. Sources: `qubes/vm/dispvm.py` (`private` with `snap_on_start: True` and `save_on_stop: False`, from the disposable template's volume) and `run_firewall_dir` (`sources-round-10.md`).
5. 17.3, the action and the `-s` of `grep`. Accepted, and the source note of round 9 was wrong: `grep -ls` includes `-s`, which suppresses messages about nonexistent or unreadable files (GNU `grep` manual). The section now reads: "Run both blocks below as root in dom0, in a shell that `sudo -i` opens. The first block hides read errors, and the key file should be readable only by root." The Workaround: "if the key check printed `AFFECTED` without a read error, and a PAM file includes `yubikey`, keep a copy of that PAM file." `sources-round-10.md` corrects the note.

### Non-blocking

1. The time of 4.19.6-9. Fixed: "reached both dom0 testing repositories on 15 December 2026".
2. 0D, "The second one is clearer" and the guest types. Fixed: "For the second, XSA-552 says that Xen 4.18 and later are vulnerable on x86. It adds that PV, HVM and PVH guests are all believed to be able to use the bug if they have more than one vCPU. Qubes OS 4.3 uses Xen 4.19. So you are affected if the second command lists a qube other than dom0 with `VCPUS >= 2`, and dom0 doesn't run `xen-hypervisor` 4.19.6-9 or later yet." The restart is in Workaround and Verify.
3. 0D, "They only applied to source snapshots". Fixed, after reading the evidence note: these are the old patches 02 to 09 of `patches/fourth-pass/`, not the patches of `patches/verified/xen-qemu/` that were built and booted. The note says: "passed an application-only check against copied snapshots. They were not built into a Xen hypervisor or booted in the Qubes lab." The page now reads: "Don't boot the old Xen patches 02 to 09 in `patches/fourth-pass/` as a security update. They were only checked to see that they apply to copies of the source, and they were never built or booted."
4. 0A, a failed read in the loop. Fixed (table above).
5. 11, what no output means, and a split. Fixed: "No output means that the old policy file is missing or empty, and that no line in either `policy.d` directory starts with `qubes.Gpg`." The paragraph is split before the order of the files.
6. 11, the GnuPG commands. Fixed: `gpg --batch --with-colons --list-keys`.
7. 20, "the search lists nothing". Fixed: "If the bind mount or the search fails, the result is inconclusive. If the mount worked, still run the `umount` line." Verify: "stop if the bind mount fails ... Run the `umount` line whenever the mount worked."
8. 18.4. Fixed: "Before you accept an empty result, run both listings again without `2>/dev/null`, and make sure that they print no error."
9. 10.1, what the loop lists. Fixed: "It prints the global setting and the waiting disposables of `default-dvm`. Then it lists each disposable template that has waiting disposables, with its own maximum if it has one."
10. and 11. Structure and record: kept, as the critic asks.

### Choice

B and C. The decisive failure condition now stands beside each affected command.

## Gemini 4 Neon

### Non-blocking

1. The time. Fixed, as GPT's point 1.
2. 0A, shut the template down. Fixed, as GPT's blocking point 3.
3. 0D: Verify now says "This checks the fix for XSA-552 only, because 4.19.6-9 has no fix for XSA-542" (`xen.spec.in`: patches 0510 to 0514 are XSA-543, 537, 538 and the two of XSA-552). Am I affected? excludes dom0. The opening reads "so our tests demonstrated neither effect".
4. 21.2 and 21.1: "note that" is gone, the mode applies to both places, and both sections give the reach of a template or disposable template, with `sys-firewall` as the example.
5. The introduction now covers Am I affected? and Verify, and fallbacks as well as empty results.
6. 11, the old policy file. Fixed, as GPT's point 5.

## Gemini 4 Carbon

### Non-blocking

1. The time. Fixed.
2. 0D, the restart and "our tests". Fixed: "dom0 doesn't run `xen-hypervisor` 4.19.6-9 or later yet", the Verify part, and the opening.
3. 21.1 and 21.2: the reach of a template is in both, and 21.2 says "as root".
4. 22: "In dom0, look at the headers of the local Wyng cache, as root in a shell that `sudo -i` opens." and "The block hides error messages, so no output means that there is no local cache, or that it couldn't be read."
5. Section 1, the 38-word sentence. Fixed: "You are affected if the running kernel is older than 7.3.7-2, 6.18.66-2 or 6.12.120-2 in its series and the module `xen_blkback` is loaded. For example, 6.18.64 and 6.18.66-1 are older."
6. to 9. Structure, evidence tiers, the trade-off for inherited blocks and the disclosure: kept, as the critic asks.
