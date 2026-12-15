# Round 3 (prose): responses

Critics: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (4 blocking). Gemini 4 Carbon timed out after 900 s for the third time and gave no critique; it counts as not done.

Text only; the code is unchanged (tree `d307e4e6`). The body went from 62,255 to 63,787 characters, under the limit of 65,536.

Where the two critics pull apart, the description skill decides, because it records what this project's maintainers write. GPT asks to name more checks in the visible text. Neon asks for verification in one or two sentences plus the table, as D2.1 item 4 and D2.5 say ("Verification: one or two sentences"; never "lists of untested items", "numbers from other runs"). So the visible text keeps two verification sentences, the table, one must-keep-working sentence pair, the Btrfs result, the untested case and the proof link. The repeat run and the separate checks are in their folds. For the folds, GPT asks for complete commands and output. Both critics accept cutting repeated diagnostics to stay under GitHub's limit, so every invocation and exit status is in, the official stage 5-6 output is complete apart from salt's module listing, and each fold says what `[...]` left out.

## GPT 6.3 Astra

Blocking:

1. "The exposure needs one of the two storage setups that QSB-078 names" conflated the QSB with the Btrfs result. Fixed: "QSB-078 treats this exposure of LVM in dom0 to a qube's data as a security issue. The systems it counts as affected have an LVM pool in dom0, and either ephemeral volatile volumes or a non-LVM pool next to it." The Btrfs sentence says that QSB-078 leaves Btrfs installs out because dom0 has no LVM pool there. It also says what the official and the patched stage 5 did there.
2. "an RPM built from this commit". Fixed: "an RPM built from the same source tree as this commit". The build fold's first line says that 2826c7a0 and 6974a16 are unsigned commits with tree `d307e4e6`.
3. Commands and output in the folds. Fixed:
   - The official run shows the complete output of stages 5 and 6, from `official-stages-5-6-full-output.txt`. Only the module listing that salt prints is cut, and the fold says so.
   - The patched run keeps its LVM lines. Its first line says that the rest of the stage 5 and 6 output is the same as in the official run, line for line, and links both full outputs, so the comparison can be checked. A `diff` of the two files that ignores the "Added N devices" line prints nothing.
   - Both runs show the stage 4 command and exit status, and link the stage 4 output (13 KB each, the template upgrade).
   - The Btrfs fold now has both runs' stage 4 and stage 5-6 commands with exit statuses, the version and boot headers, the `pvs` before stage 5, the stage 5 LVM lines, the devices file after stage 6, and the after-reboot blocks.
   - The regression fold quotes the commands of both normal-use runs verbatim (lines 10 to 38 of `normal-use.sh`).
   - The collision, repeat-run and limit folds link the scripts that ran their commands (`collision.sh`, `finalize-cases.sh`, `limit.sh`), because those logs print results.
   - Cut for size, each named in its fold: repeated listings, the qubes' block-device lists, the stage 4 output, salt's module listing, and repeats of the container's device-mapper lines. Whole logs don't fit next to each other under 65,536 characters; every fold links its full logs.

Non-blocking:

4. Title and tag. Kept.
5. Sentence 1. Fixed: "A compromised qube can make an in-place upgrade from R4.2 add one of its volumes to the disks that LVM in dom0 uses." The attacker is the subject and the persistence follows ("and this lasts across reboots").
6. "The attacker is a qube" repeated the subject; joined propositions. Fixed: "The qube has to be running during stage 5 and keep a complete volume group on that volume." "Default installations aren't affected." and "Each system goes through this upgrade once." are separate sentences.
7. "runs its check". Fixed: "applies the default filter of the R4.2 lvm2 package to both the `vgs` check and the import".
8. The lvm.conf reason. Fixed: three sentences ("If `lvm.conf` sets a `global_filter`, stage 5 uses that one." "QSB-078 told users to allow a root device that the default rejects in their own filter." "Forcing the default would leave their root volume group out of the devices file.").
9. Container sentence. Fixed: "On `main` such a file stays empty ([container test](...))." The version of lvm2 is in the container fold's summary only.
10. Possessive ambiguity, header. Fixed: "each wrote a complete volume group onto its volatile volume at boot"; the table's first column is headed "Package".
11. "Each package gives the same result". Resolved by removing the sentence from the visible text, as Neon asked. The repeat run is in its own fold ("Stage 5 with the devices file removed before each run, ...").
12. "normal use ... works". Fixed by naming the check as what it is: "the system passed the same normal-use checks as after the official upgrade". The list of those checks and their commands is in the regression fold. The two additional volume groups are one sentence, and the untested case stays.
13. Btrfs wording. Fixed: "On R4.2.4 installed on Btrfs, the official stage 5 still added the volatile volumes of both qubes, which sit on the file-reflink pool, and the patched one added none."
14. Both limits visible. Kept: the repeated `--finalize` and the stage 3 interval, then the question.
15. Fold summaries. Fixed: "the same write by sys-net changes nothing, and starting and creating a qube still succeed"; "only the upgrade script differs in the RPM payload, and shellcheck reports the same findings as on main".
16. Trailer. Kept; S6 exception recorded in NOTES.md.

## Gemini 4 Neon

Blocking:

1. Precondition against Btrfs, boundary. Fixed: the boundary is "this exposure of LVM in dom0 to a qube's data". The affected systems are those that QSB-078 counts, with an LVM pool in dom0. The Btrfs result is a non-LVM regression clause that says why QSB-078 leaves it out, and that both qubes sit on the file-reflink pool.
2. Repetition and verbosity. Fixed:
   - The symptom and the four grounds form one paragraph. The grounds no longer repeat the run result; they say "The results below come from a real upgrade of R4.2.4."
   - The container sentence has no version string.
   - Verification is two sentences plus the table, then one sentence pair for what must keep working, the Btrfs result, the untested case and the proof link. The repeat run is left to its fold.
   - Not done: a third table row. GPT asked to keep the repeat run folded, and the table compares the two packages only.
3. D0 faults. Fixed:
   - Sentence 1 has no "it", and "at every scan" now belongs to "reads" ("LVM in dom0 then reads the metadata on that volume at every scan").
   - "the entry" is gone.
   - QSB-078 is named once per sentence, with "it" only inside the same sentence.
   - The lvm.conf reason is split into three sentences.
   - Runs are in the past tense and behaviour in the present.
   - "Stage 5 ... Stage 5 also" is now one subject.
   - The Btrfs pronoun is gone.
   - "this change" is left only in the table, and "this commit" once in the verification sentence. The text has more short sentences ("Default installations aren't affected." "Each system goes through this upgrade once." "If `lvm.conf` sets a `global_filter`, stage 5 uses that one.").
4. Fold commands, headers, script links. Fixed (GPT point 3): the Btrfs fold has the commands, exit statuses, version and boot headers, and its first line names what `[...]` cut. The repeat-run fold links `finalize-cases.sh`, and both collision folds link `collision.sh`.

Non-blocking:

5. "status lines of the log filter". Fixed: no fold mentions a log filter. Each says only "`[...]` marks lines left out here" or names the kind of output cut.
6. "its check". Fixed: "the `vgs` check".
7. Qube names. Fixed: the visible prose writes `sys-net` and `work` in backticks every time. The three service qubes are "the net, firewall and USB qubes", the project's terms. Fold summaries are plain text, because GitHub shows backticks inside `<summary>` literally. "the qubes' volume groups" became "the volume groups of running qubes".
8. Unsigned commit hashes. Fixed: the container fold and the build fold say that the logged commits are unsigned commits with the tree `d307e4e6` that this PR ships.
9. Fold summaries. Fixed: the repeat-run summary names the colliding `qubes_dom0` case ("also while sys-net shows a volume group named qubes_dom0"). The limit summary is in the past tense throughout ("kept ... removed").
