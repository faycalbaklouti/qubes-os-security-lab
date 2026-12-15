# Round 5, the arbiter round: decisions and answers to every point

Written by Claude Opus 5.5 (`ai-gateway-anthropic` route) on 14 Dec 2026, in a turn where Claude Fable 5.2 declined. Four rounds had run, so step 5 of the council skill applied: one round that asks which side the maintainers would take on each open point, and the author follows it.

Size, `style_check.py`: the comment had 333 visible words before and has 328 now. The #904 sentence is gone, and "disposable template" is now written in full twice. The README had 1636 visible words before and has 1653 now: the critics asked for the deletion warning, the commits of the branch check and the cleanup details.

## Decisions on the open points

1. **README scope sentence (GPT's first blocking point in round 4).** Resolved, say GPT 6.3 Astra and Gemini 4 Neon. Gemini asked for the year and the checked commits as well. Applied: "on 14 Dec 2026, neither `release4.3` at d092db8b nor `main` at a9419362 had it."
2. **Hidden cleanup failure (GPT's second blocking point in round 4).** Resolved, say both. Both found the new clause "which stayed until the test system was shut down" unsupported, because `99-cleanup.log` records no shutdown. Applied: "Removing the two VFs failed with `Operation not permitted`, and they were still present when the cleanup finished." Following Gemini, the sentence before it now also names the restored entry points and the removed extension. Both are in `install-stock.log`: no `sriov.py`, and "(no sriov entry point)".
3. **Comment length.** All three arbiters keep the manual sentence and the two journal lines. The two independent arbiters split on the #904 sentence: GPT 6.3 Astra moves it to the proof page, and Gemini 4 Neon keeps it. The third critic slot was configured as Claude Fable 5.2 but answered by Claude Opus 5.5, the model that revised these texts, so its vote doesn't count as independent. It would keep the sentence, but it showed that the sentence credits #904 with a rule older than #904. On the PR base, the dom0-only check already covers `created-by-` tags, and #904 added the other prefixes. The evidence decides, not the votes. The cut pass of D1.5 deletes sentences that explain Qubes basics to Qubes maintainers, and marmarek merged #904 himself. Ben objected to repeated material in [#905](https://github.com/QubesOS/qubes-core-admin/pull/905). The README keeps the precedent with the right scope ("which QubesOS/qubes-core-admin#904 extended"). **Applied:** the sentence is removed from the comment, and the manual sentence and the journal lines stay.

## GPT 6.3 Astra

Blocking:

- The live instructions don't say that the scripts delete existing qubes named `pool-dvm` and `restore-store`. **Fixed.** I checked: `02-backup.sh` lines 13-15 kill and remove both if they exist, and `03-run.sh` line 11 removes `pool-dvm`. The warning before the live commands now reads: "Don't run them on a system you use: they replace files of qubes-core-dom0, restart qubesd, and delete any existing qubes named `pool-dvm` and `restore-store`."

Non-blocking:

- Open point 1 is resolved. **Kept**, with Gemini's addition of the year and commits.
- Open point 2: drop the unlogged shutdown clause. **Fixed** (see decision 2).
- Open point 3: keep the manual line and the journal lines, move the #904 sentence to the proof page. **Applied** for the #904 sentence (see decision 3). The manual line and the journal lines stay.
- "once this PR is merged" claims more than the tested head. **Fixed:** "with the current version of this PR".
- "sets every feature" should be "tries to set". **Fixed** in both texts. The restore loop sets each feature inside a `try` and logs a failure (`restore.py` lines 2143-2148 at v4.3.36), and `run-pr-check.log` shows a refused call.
- README line 3 reads as a guarantee. **Fixed:** "dom0 assigns a matching SR-IOV virtual function (VF) to each new disposable of that template, if one is free."
- README line 10, "dom0 has VFs only if the user created them". **Fixed** another way: "Paranoid mode is opt-in, and the extension only assigns VFs that already exist in dom0: creating them is not part of it." The extension's own docstring says this ("Creating the VFs is not part of this extension"). The point Claude Fable 5.2 asked for in round 4 stays: the user doesn't need to have set `sriov-pool`.
- README line 113, the shutdown is conditional, and drop "With other hardware ...". **Fixed:** "The first script stops sys-net, sys-firewall, sys-whonix and sys-usb if they run, then creates the VFs on the emulated NIC of the test system. The scripts are written for that NIC, and its PCI addresses appear in `lib.sh` and in two log filters." The two filters are `01-vfs.sh` line 42 and `03-run.sh` line 56.
- README line 131, heavy subject. **Fixed:** "The other two install logs list their file hashes: ..."
- Keep the proof structure, the permission question, the dated KSM reading and the disclosure lines. **Kept.**
- Not independently checked by the critic: the unit source, the scripts that were not inputs, the host reading, the upstream trees. **No change.** These are in the proof folder, the lane notes or the upstream repositories, and the judge publishes the folder as a whole.

## Gemini 4 Neon

No blocking point. Non-blocking:

- README line 126: the shutdown clause, and say that the entry points were restored and the extension removed. **Fixed** (see decision 2).
- README line 3: the year and commits, and the unconditional VF sentence. **Fixed** (see decision 1 and GPT above).
- Comment: "the restored template" twice. **Fixed:** "the restored disposable template" in both places.
- README line 131: heavy subject, and "the other two runs". **Fixed** (see GPT above).
- README: past tense in table row 4 ("because qubesd refused the call"), "In the first, second and fourth runs", and "each live log" in the KSM line. **Fixed.**
- Open point 3: keep all three elements. **Applied** for the manual line and the journal lines. **Not applied** for the #904 sentence (see decision 3).

## Claude Fable 5.2

The slot was configured as `anthropic/claude-fable-5-2`. After provider failures it was answered by Claude Opus 5.5 (SUMMARY.md: "actual: claude-opus-5-5"). Claude Opus 5.5 also revised these texts, so this critique doesn't come from another model than the reviser. Its points are answered like the others, but its verdict is not counted as independent. No blocking point. Non-blocking:

- Open point 1 is resolved; name the commits on the page. **Fixed** (decision 1).
- Open point 2: the shutdown clause goes past the log. **Fixed** (decision 2).
- The #904 sentence credits #904 with the whole rule. **Resolved by removal** (decision 3). The README already says #904 "extended" the check.
- README: name an alternative that evaluates the caller's device-assign policy instead of "dom0 only", marked as untested. **Not applied.** It is an untested design option. The comment leaves the design to the maintainers and asks the question. New untested material after the arbiter round would need a review of its own. The first attempt's plan (`superseded-attempt-1/PLAN.md`) lists it among the fix options.
- Every factual claim matched the logs. **No change.**
- Council record: list this critic as Claude Opus 5.5. **Done** in SUMMARY.md and in the queue item. The disclosure lines already name Claude Opus 5.5 under review.
- Open point 3: keep all three elements. **Applied** for the manual line and the journal lines, **not** for the #904 sentence (decision 3).

## Next

Round 5 ended blocking, on one point that is now fixed. The arbiter's decisions are applied, so round 6 only confirms that the final texts apply them exactly and claim nothing beyond the logs.
