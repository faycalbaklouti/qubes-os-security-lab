BLOCKING: none

NON-BLOCKING:
- README, "The Limits section says KSM was "on at the KVM host, read there at 21:04 UTC after the runs"" | No log, script or diff given here records that reading. Each live log has only `ksm_run=0 in dom0`, from `lib.sh` `ids()`. Round 5 kept the sentence and said the reading is in the lane notes. Put that reading into the proof folder, for example `live/host-ksm.log` with the command and its output, and link it from this line. Otherwise, cut the sentence to "KSM was off in dom0 (`ksm_run=0` in the first lines of each live log)."
- README, "the lead says "once the open pull request QubesOS/qubes-core-admin#1013 is applied"" | Round 5 replaced "once this PR is merged" with "with the current version of this PR" in the comment, because the tests cover one head only. The README lead still reads as if it covers any future version of the PR. Rewrite: "with the open pull request QubesOS/qubes-core-admin#1013 at head b4f3f4ce applied." This is consistency with the comment, not a missed decision: GPT's point quoted the comment.
- README, "the dom0-only check section says the handler "has the name and message of the handler for `PROHIBITED_FEATURES` in `qubes/ext/admin.py`, and the dom0 exemption of the tag check next to it"" | The diff shows the new handler. Nothing given here shows the admin.py code it copies. Add one permalink to those lines of `qubes/ext/admin.py` at 16d5a733 so the claim can be checked. It is the same kind of link as `[sriov]` and `[policy]`.
- Disclosure lines | The comment lists "text" before "review". The README lists "review" before "text". The models are the same in both. Use one order in both, for example the README's order.

CHOICE: n/a. Plan option A (one top-level comment) was already chosen and stays. I checked every round-5 decision and found each one applied exactly:
- **Decision 1:** the README lead now ends "on 14 Dec 2026, neither `release4.3` at d092db8b nor `main` at a9419362 had it."
- **Decision 2:** the cleanup sentence now reads "Removing the two VFs failed with `Operation not permitted`, and they were still present when the cleanup finished." The sentence before it names the entry points and the removed extension. 99-cleanup.log (`sriov_numvfs=2`) and install-stock.log ("(no sriov entry point)", no `sriov.py`) back both.
- **Decision 3:** the #904 sentence is gone from the comment. The manual sentence and the two journal lines stay. The README keeps "which QubesOS/qubes-core-admin#904 extended".
- **GPT's points:** the README warning names the deleted qubes. The comment says "with the current version of this PR". Both texts say "tries to set". The VF sentence ends "if one is free". The opt-in and VF-creation sentence is in. The first script's step is conditional and the PCI addresses are named. "The other two install logs list their file hashes" is in.
- **Gemini's points:** the comment says "restored disposable template" twice. Table row 4 is in the past tense. The text says "In the first, second and fourth runs" and "each live log".

Apart from the KSM host reading, every factual claim matches the logs:
- The three policy lines are the same in all four run logs.
- The `KeyError` happened in the stock, pr and pr-check runs, and not in pr-fix9963.
- The VF went to disp4049 as `required`. `lspci` inside listed 8086:10ca, and Xen showed d17 = disp4049.
- In the pr-check run, qubesd refused the feature call ("permission denied for call b'admin.vm.feature.Set'+b'sriov-pool'") and `sriov-pool` was empty.
- In the dom0-sets-feature run, the disposable got a VF.
- The five unit logs match the table, including the two skips and the commits.
- The backup listed size 0, and the install-pr hashes match the base.
- `rpm -V` lists only `.pyc` files and `/var/run/qubes`.

VERDICT: ready after the non-blocking changes
