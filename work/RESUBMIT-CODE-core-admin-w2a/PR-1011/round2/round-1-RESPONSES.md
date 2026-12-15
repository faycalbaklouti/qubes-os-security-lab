# Responses, round 1 (plan), QubesOS/qubes-core-admin#1011

Author: anthropic/claude-fable-5-2. Valid critics: openai/gpt-6.3-astra (chose C, revised) and
ai-gateway/gemini/gemini-4-carbon (chose B, amended). ai-gateway/gemini/gemini-4-neon returned an empty file and
anthropic/claude-opus-5-5 one routing sentence; both are recorded as not done. The revised plan is PR-1011/PLAN.md
in the lane dir.

Scope note used below: this lane writes the patch and its commit message. The PR description, title and reply
are written by the prose step from FACTS.md after the shape round and get their own council round.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1: B drops a case a maintainer raised (unman: the IP stays when `netvm` changes; our reply promised to refuse that move) | Rejected as a reason to add the code, accepted as a fact the texts must handle. unman's remark answered our proposal to refuse duplicate IPs per net qube when the property is set; a check at start time covers a `netvm` changed while the qube was halted. The live move stays unchecked. Evidence for keeping it out: the task asks for the smallest change that fixes the reported symptom; marmarek's last word is "as long as they are not running at the same time" with no request for property hooks; C's correct form (next point) is about three times B's size and touches `app.py`. The plan now records that our 11 Dec comment claimed more, that it cannot be edited (unman replied), and that the revision reply must correct it. The live paths go into a tracker note with the pre-set design. |
| B2: "C closes the live netvm path" is false; validate before detaching, reuse pre-set for resets, validate `default_netvm` as a group | Accepted. Option C is rewritten: the check has to sit in `on_property_pre_set_netvm()`, cover paused qubes and resets, and `default_netvm` needs group validation; `attach_network()` is named as the wrong layer. That description is the reason C is not chosen. |
| B3: the test would pass with a check placed after the firewall write; cover IPv6 alone, absent IPv6, other net qubes, a starting peer, a refused move | Accepted in part. The test asserts that QubesDB gets no write on a refusal, and moving the check after the writes makes it fail (logs/unit-arms-and-mutations.txt). It runs once for `ip` and once for `ip6`, and each run first starts with different addresses and `ip6` unset, which catches a missing `None` guard. Rejected: tests for other net qubes (the loop only visits `self.netvm.connected_vms`), for a peer in mid-start and for a refused move; the first two would exercise a guard, not a behaviour named in the commit message, and the third is not in this change (rule CG5 of the #999 study). The clone scenario is repeated on the rebuilt RPM. |
| NB1: "contradicts marmarek on clones" is inaccurate | Accepted. Now: A changes what a disposable inherits (`clone=False`), which the issue did not ask for. |
| NB2: "covers every path", "25 places" | Accepted. Now: A tracks live interfaces across property changes and reloads; 19 lines read or write `_active_net`. |
| NB3: specify the one pass | Accepted. Option B names `self.netvm.connected_vms`, the placement before `reload_connected_ips()`, the skipped `self`, the absent IPv6 and the error text. |
| NB4: opening description | Accepted, problem section rewritten with "net qube" and the observed `drop` to `accept`. |
| NB5: "unman's last word names the root cause" | Accepted. The plan quotes him with "perhaps" and says he still opposes copying the address. |

## ai-gateway/gemini/gemini-4-carbon

| Point | Answer |
|---|---|
| B1a: name `connected_vms`; compare addresses before the power state | Accepted, fixed in the code: the address comparison comes first, `is_halted()` is called only for a qube with the same address. |
| B1b: treat a sibling in "Transient" as active before `is_halted()`, because `set_power_state()` resets a never-defined domain to "Halted" | Rejected for this patch, recorded for the tracker. The reset is in main: `set_power_state()` returns "Halted" whenever libvirt does not know the domain yet, for every caller, for example `admin.vm.List` (`qubes/api/admin.py:161`). Reading another qube's private `_power_state` here would add a branch for two same-address qubes that start for the first time within the same moment; nothing reproduced it (rule CG4, class (c) and (d)). The reported case is not affected: the running qube's state is "Running". |
| B1c: do not name the other qube in the exception | Accepted. The message names the address and the net qube, both properties of the qube being started. No extra log line is added; `notify_failed_startup()` already logs the refusal for the starting qube. |
| B2: `ip6` branch uncovered, `None == None`, QubesDB untouched on refusal, three arms, CI commands, live run | Accepted. See "Test" and "Verification of the B tree" in the plan. |
| B3: commit history, message, title, description, folds, thread consistency | Accepted for history and the commit message (section "Commit": one replaced commit, unprefixed subject, 6-line body, `Fixes QubesOS/qubes-issues#11365`). Title, description, folds and the revision note go to the prose step (scope note); the plan lists what the reply must correct. |
| NB1: `clone=False` explanation | Accepted (same as GPT NB1). |
| NB2: `attach_network()` is the wrong layer | Accepted, in option C. |
| NB3: fixture constraints | Accepted; the second qube is added through `app.domains._dict` as `setup_netvms()` does, and `is_halted` is patched like `test_180_shutdown` patches power state. |
| NB4: plan and commit prose | Accepted for the commit message: "net qube" is not used there because the code and this repository's history say "netvm" (`git log -- qubes/vm/mix/net.py`); "manually set IP" is used, "static" is gone, the subject has no prefix. |
