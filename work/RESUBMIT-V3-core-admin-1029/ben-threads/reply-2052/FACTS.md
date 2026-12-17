# Facts for the reply to ben-grande's review comment 4948174133 on QubesOS/qubes-core-admin#1029

Input for prose_writer.py, not a text to post. Written 17 Dec 2026 by Claude Opus 5.5 from the PR head 5d9c809f, qubes-core-admin `main` fb2b66d8 (qubes/vm/mix/net.py lines 596-628, qubes/app.py lines 2037-2070), the Whonix and Kicksecure qubesd add-ons, and the heads of QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78.

## What we answer

ben-grande, inline review comment 4948174133 (16 Dec 15:13 UTC), in the review thread on qubes/app.py line 2052 of #1029: the line `vm.check_emulated_nic_netvm_change(newvalue)` in a new first loop of `on_property_pre_set_default_netvm()`, under the comment `# refuse before the first qube is detached`. Verbatim:

> I am trying to understand this response. What you mean is that you are moving part of the `pre-set` check earlier because the `pre-set` has `detach_network`, and if some qube fails on `pre-set`, it could stop loading for other qubes. But the new function is not theonly possible failure/rejection on `pre-set`, there is also the `QubesVMNotStartedError` if the new netvm is not running.
>
> Can you try to move the `detach_network` to `property-set:netvm` instead? One of the reasons the deferred feature is being set on `pre-set` is because `detach_network` is there, if it could be moved to `set`, we'd have less of such issues.

The response he is trying to understand is ours from 14:53 UTC in that thread:

> The second loop fires `property-pre-set:netvm` per qube. Since the handler ends with `detach_network()`, a later qube could refuse after earlier ones had already detached. The refusal leaves `default_netvm` unchanged, so `on_property_set_default_netvm()` never runs and those qubes stay disconnected. The first loop checks all qubes before detaching any. Without those three lines, the new app test fails because `detach_network()` is called twice. The `pre-set` check covers direct `netvm` changes and has no side effects when repeated.

The reply goes in his thread. He asked to understand, so explain in plain words first: what moved, why, and what happens to the other qubes when one is refused. Then answer his request about `detach_network`. Ask no question here: whether to close #1029 is asked in the other thread.

## Facts

1. I added a first pass for the new check only. In a `default_netvm` change, #1029 runs the emulated NIC check for every qube that uses the default, before the existing loop that fires `property-pre-set:netvm` for each of them. Everything else still runs in `pre-set` as before, `QubesVMNotStartedError`, the deferred netvm feature and `detach_network()` included. The handler keeps its own call of the check for a direct `netvm` change.
2. Why: the `pre-set` handler ends by detaching a running qube from its net qube. The new check can give a different answer for each qube, because it depends on that qube's own stubdomain. Run only inside the handler, it could let the first qubes in the loop through, and so detach them, then refuse a later one.
3. What happens to the other qubes then: the refusal aborts the `default_netvm` change before the new value is stored, so `property-set:default_netvm` never fires and nothing attaches the qubes that were already detached. They stay without network while their settings still show the old net qube. With the first loop, the refusal comes before any qube is detached, so all of them stay on the old default net qube.
4. `QubesVMNotStartedError` works differently: in a `default_netvm` change every qube gets the same new net qube. If that net qube stays stopped, the first running qube refuses the change before any qube is detached. The new check can instead pass for some qubes and refuse a later one. (Don't claim more than that: the handler reads the net qube's state for each qube, so there are edge cases.)
5. Moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses. I haven't tried it yet, because whether #1029 stays is open (that question is in the other thread). Don't claim the move removes the other things `pre-set` does.
6. Neither QubesOS/qubes-vmm-xen#231 nor QubesOS/qubes-vmm-xen-stubdom-linux#78 changes qubes-core-admin. If #1029 closes, its first pass goes with it.

## Leave out

Line numbers, the unit test name and its output (our earlier reply mentioned the test), libxl and stubdomain details, the MiniOS stubdomain, a question, process or lane names, and any model name outside the last line.

## Last line, exactly

Written with AI assistance (code read by Claude Opus 5.5 and checked by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).
