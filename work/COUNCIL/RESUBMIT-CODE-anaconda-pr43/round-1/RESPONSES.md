# Responses, round 1 (plan), QubesOS/qubes-anaconda#43

Author of the plan and of these answers: anthropic/claude-fable-5-2. All three critics choose option A; one wants the disk wait kept. The decision is recorded at the end of PLAN.md.

## openai/gpt-6.3-astra

BLOCKING

1. Keep `wait_for_disks` on ordinary boots. Rejected. Upstream added the wait for this feature: `docs/release-notes.rst:291` is titled "Wait 5 secs during boot for OEMDRV devices (#2171811)" and `docs/boot-options.rst:662-675` ends "This functionality could be used to load kickstart and driverdisks." The function has two callers, the OEMDRV kickstart rule and the driver-disk loop; the loop keeps calling it for every explicit `inst.dd=<disk>` (`driver-updates-genrules.sh:45`), so `inst.wait_for_disks=` still works there. The install media and an explicit kickstart have their own waits (`wait_for_dev /dev/root`, `wait_for_kickstart`). Keeping a wait with nothing left to wait for would add a branch to upstream code that the fix doesn't need. The other two critics take the removal, and the queue's idiom is deletion (0034). The patch description names the change in one sentence.
2. No matched baseline, no independent check of the two rules. Accepted. Hooks from the pre-patch build and from the branch build go into the initrd the same way; the stock initrd is the as-shipped arm. Runs with the same OEMDRV stick: no option (both markers, none, both again), `inst.ks=hd:LABEL=OEMDRV:/ks.cfg` alone, `inst.dd=hd:LABEL=OEMDRV` alone, a bare `inst.dd` for the menu, and `inst.ks=hd:LABEL=QUBES_OEM` with the OEMDRV stick attached.
3. The outer commit. Accepted; the plan's wording was wrong. Both messages are rewritten, the co-author trailer goes, the embedded `From:` gets our commit identity, `Fixes QubesOS/qubes-issues#11406` stays last in the outer commit.
4. "An unsigned one ran as root before stage 2" overstates. Accepted: the texts say that the RPM's systemd drop-in and the kickstart's `%pre` ran as root in the installer. No claim about the installed system. FACTS.md corrects the test attribution of the 12 Dec run (hooks came from the patched source tree, not from a built RPM) and links the new runs separately.

NON-BLOCKING

- Both generators, stage 2 left alone, wording "Only these two rules fetch files from OEMDRV automatically". Accepted.
- One numbered patch and its spec entry; "Remove the automatic rules and retain explicitly requested disks"; 0034 as the precedent. Accepted.
- Tarball check, `host-fc41` builder command, "built from the branch", real default entry with `rd.live.check`, QUBES_OEM arguments against GRUB's own selection. Accepted: the builder command is run on the final tree if our hosts allow; one run uses the menu's default entry arguments; FACTS.md says the QUBES_OEM run tests the entry's arguments, not GRUB's choice of the entry.
- Opening wording and "requested hardening". Accepted in the patch description.

## ai-gateway/gemini/gemini-4-neon

BLOCKING

1. Outer commit: trailer, subject style, duplicated rationale. Accepted: no trailer; subject "Do not auto-load kickstart or driver updates from OEMDRV" (sentence case, no prefix); the outer body names the patch file and what it removes in two lines; the reasons live in the patch description; `Fixes` last.
2. Conflated triggers, `%post` and target-system claims, framing. Accepted: the description gives each rule its own condition, drops both claims and presents the change as the hardening marmarek agreed to.
3. Must-keep-working list. Accepted: a bare `inst.dd` (the menu must still start) and a `QUBES_OEM` kickstart boot with an OEMDRV stick attached, stock and branch.

NON-BLOCKING

- 0019 is not a deletion patch. Accepted: the precedents are 0034, 0018, 0029 and 0015.
- D0 points and the issue reference inside the patch. Accepted: rewritten; the description ends with `QubesOS/qubes-issues#11406`.
- `rel` in "Left out". Accepted: version, rel and changelog stay untouched.
- Unit tests can't fail on this diff; tarball check; `sh -n`/`bash -n`; shellcheck diff; hook paths. Accepted: the dracut unit tests are labelled an unaffected regression check; the build verifies the tarball's SHA-512; the syntax checks and a shellcheck comparison are recorded; the overlay uses the paths the ISO's own initrd has (`var/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh` and `55-driver-updates-genrules.sh`). FACTS.md states that a rebuilt ISO and a full installation are not tested.
- Trade-offs and handoff. Accepted: PLAN.md's decision lists the disk wait, stage 2's `ignore_oemdrv_disks` and why this stays a Qubes patch; the commit is unsigned for the judge, with the tree hash.

## anthropic/claude-opus-5-5

BLOCKING

1. Outer commit untouched. Accepted, as above, in the form this repository uses when it adds a patch (98e5609).
2. Wrong trigger conditions in the plan and in the header. Accepted: "Without inst.ks=, the dracut stage uses /ks.cfg ... Without the interactive inst.dd menu, even with inst.ks=, it also applies driver updates ...". FACTS.md tells the prose step that the issue's sentence "the QUBES_OEM entry is not affected" is wrong for the driver half: after the patch such a boot no longer takes driver updates from an OEMDRV volume.

NON-BLOCKING

- Header sentences (S6, W3, W5, S11, T7, W3/S8) and the three terms for one thing. Accepted: rewritten with "volume labeled OEMDRV" throughout, no `%post`, no patch 0019, positive last sentence.
- Subject. Accepted as proposed; the patch is regenerated with `git format-patch --start-number 48`, and the `Patch0048:` line matches the new file name.
- Who controls the input. Accepted: "A qube can put that label on any drive it can write to."
- The 5-second wait. Accepted: "Boots without inst.dd=<disk> no longer wait 5 seconds for disks, a wait upstream added for OEMDRV."
- Must-keep-working list. Accepted, as above.
- `rpmbuild` has no `--fuzz` option; CI's builder; payload comparison. Accepted: the build log shows `patch -p1 -s --fuzz=0` from rpm's default; the builder command as above; FACTS.md records that the base and branch `anaconda-dracut` payloads differ only in the two scripts, with their sha256.
- Dracut unit tests. Labelled as unaffected; shellcheck is local only.
- Stage 2's `/run/install/ks.cfg` branch must stay. Accepted: every fetched kickstart reaches stage 2 through it.
- Precedent 0034 and 0015. Accepted.
- Re-check main before pushing. Passed to the judge in push.md.
- PR body. For the prose step, from the final diff.
