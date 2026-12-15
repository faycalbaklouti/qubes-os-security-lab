# Round 4 (prose): responses

Critics: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (4 blocking), Gemini 4 Carbon (0 blocking, "ready after the non-blocking changes"). All three gave valid critiques.

Text only; the code is unchanged (tree `d307e4e6`). The body went from 63,787 to 63,958 characters, under the limit of 65,536. The collision commands were added, the `[...]` cuts were extended to directory entries and LVM's fixed comment line in the device listings, and the official stage 5-6 block was cut to its stage, LVM and snapshot lines.

This is the fourth round. The skill's arbiter round (round 5, `--question`) follows on this revision.

## Blocking points

1. GPT 1, "at every scan, and this lasts across reboots". Fixed with GPT's wording and the commit message's: "The entry survives reboots, and LVM in dom0 can then read metadata supplied by the qube on later scans."
2. GPT 2 and Neon 4, "The results below come from a real upgrade of R4.2.4." Fixed: "After a real upgrade of R4.2.4 with the official package, LVM in dom0 listed the logical volumes of two such qubes, even after a reboot." The collision stays in the table: it is a denial of service, not the security ground (GPT).
3. GPT 3, fold commands and the "complete output" label. Fixed. The official collision fold now quotes the commands of both collision runs verbatim (`collision.sh`, lines 8 to 20 and 24 to 37). The patched collision fold refers to them. The stage 5-6 block is labelled "an excerpt of the output of that command", and its fold's first line says what was cut. The round 3 response said every invocation was present; the collision commands were not, and now they are.
4. Neon 1 and Carbon 1, "kept". Fixed: "In separate stage 5 runs with the devices file removed, the patched RPM imported a second LUKS volume group, and one that only a `global_filter` in `lvm.conf` accepts." This separates those runs from the full upgrade.
5. Neon 2, GPT and Carbon non-blocking, misplaced "in their own filter". Fixed with GPT's wording: "QSB-078 advised users whose root device the default filter rejects to set their own filter."
6. Neon 3, two "it" with different antecedents. Fixed: "QSB-078 treats this exposure of LVM in dom0 to a qube's data as a security issue. The systems at risk have an LVM pool in dom0 and either ephemeral volatile volumes or a second, non-LVM pool."

## Non-blocking points

- Paragraph 1 split (Neon). Fixed: the symptom and who can be the attacker form one paragraph; the QSB-078 scope, rarity, what was shown and the bounds form the next.
- Sentence 1 terminology (GPT, Neon, Carbon). Fixed: "the list of devices that LVM in dom0 uses". It matches "the devices file" in the cause paragraph without a file name in sentence 1 (D2.1).
- Role names (GPT). Fixed: "The net, firewall and USB qubes can be running then, and so can any qube listed with `--keep-running`." Test qubes keep their names in the verification.
- "Each system goes through this upgrade once" (GPT: can go). Rejected: it is the "how common" ground that D4.1 and the brief require in the first lines. GPT's reason (the release transition implies it) needs the reader to infer it.
- Why the check ignores the devices file (Carbon). Fixed with the patch comment's reason: "`vgs` ignores `global_filter` while a devices file is in use, so the check now runs without one."
- Container sentence (GPT). Fixed: "In a [container test](...), `main` left such a file empty."
- "these volumes" (Carbon). Fixed: "the volumes of both configurations".
- Template name and the three-clause chain (Neon, Carbon). Fixed: `fedora-41-xfce` in backticks; "`sys-net` had an ephemeral volatile volume and `work` was on the file pool. Each wrote a complete volume group onto its volatile volume at boot."
- Table label (Neon). Fixed: "official 4.2.5-1" and "patched".
- Normal-use checks (GPT). Fixed: "After both upgrades I could create, grow, clone, back up and remove a qube, and start a disposable." Each is a numbered step in the quoted commands.
- Btrfs (GPT, Neon). Fixed: "The Btrfs test system had no LVM pool, so it falls outside the configurations that QSB-078 lists. There both qubes were on the file-reflink pool. The official RPM added their volatile volumes to the devices file, and the patched RPM added none." The packages are named the same way as elsewhere.
- Limit (Neon). Fixed: "On a system already upgraded with the official package, a repeated `--finalize` with the patched RPM leaves the qubes' entries in place, because stage 5 never removes an entry." The removal with `lvmdevices --deldev` stays in the fold's summary, not in the visible text (GPT: no recovery instructions in the PR).
- Fold summaries (GPT, Neon, Carbon). Fixed: "the devices file holds only the LUKS PV after stage 5 and after a reboot"; "Stage 5 repeated with the devices file removed, including while sys-net shows a volume group named qubes_dom0: three entries with the official RPM, the LUKS PV only with this change"; "this change kept the entries for the volatile volumes of both qubes, and lvmdevices --deldev removed them".
- "Only their commit messages and the signature differ." (GPT). Deleted.
- Model line (Carbon, GPT). Fixed: Gemini 4 Carbon is in the review slot now that it gave a valid critique. The S6 warning on that line stays, as recorded in NOTES.md.
- Kept as GPT and Carbon advised: the title and `[sec:mid]`, the cause and design paragraphs, the two-row table, the repeat run in its fold, both limits and the stage 3 question, the bare issue reference.
