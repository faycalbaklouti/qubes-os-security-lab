# FACTS: QubesOS/qubes-core-admin#1041, "Set active_template before template changes" [bug:low]

This is a new body for an open PR whose code doesn't change. It is not a security item: there is no security-grounds paragraph and no attacker or "compromised qube" wording. The tag is `[bug:low]`. ben-grande called the effect "mostly usability". The qube would get the same policy decisions at its next start anyway.

## Quoted text to keep (ben-grande quoted these in his review; keep them word for word except where marked)

Visible, at the top, in this order:

> The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.

Then this sentence. It replaces the old "Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change.", which must not appear:

> The qrexec policy already uses the updated tags for calls from the old system.

Then, keep these word for word (the old sentences "I reproduced it on Qubes OS 4.4.1 (development)." and "The test showed no Tor bypass, IP address leak or code execution." are dropped from the visible text):

> Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations.

> The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

> The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

Then one new visible sentence on the open limitation (ben-grande's inline review point), with no alternative design:

> A later `pre-set` handler can still refuse the change after `active_template` has been set.

Inside the Testing and verification spoiler, keep this quoted paragraph word for word (it may be followed by the new sentences below, but not changed). Replace the old "Full record:" link with PROOF_URL:

> I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes.

## Facts for the spoiler and the folds (all on the proof page, PROOF_URL)

- Where it ran: Qubes OS 4.4.1 (development) in a KVM virtual machine. `qubes-core-dom0` was built with rpmbuild from `rpm_spec/core-dom0.spec.in`. Three runs: stock 4.4.1-1.96, `main` fb2b66d8 plus this commit, and `main` fb2b66d8 (this commit reverted). The reverted run matches the stock run line for line apart from labels and timestamps.
- Normal use, checked in the patched run: a halted qube's template change applies at once. Changing back while running restores the default `active_template`. An unnamed disposable still refuses the change while it runs. A named disposable behaves like an app qube. A pending change survives a qubesd restart. The qubesd journal has no tracebacks.
- Not covered: real hardware, a real Kicksecure template, GUI clients, and Qubes OS 4.3 (not run, because it refuses the change).

Fold 1, "Before: the installed qubes-core-dom0 4.4.1-1.96" (section A2 of the stock run, verbatim):

```
$ qvm-prefs anon-whonix template fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
```

Fold 2, "After: built from main fb2b66d8 with this commit" (section A2 of the patched run, verbatim):

```
$ qvm-prefs anon-whonix template fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
```

Fold 3, "Unit tests and lint". The command, then one line per checkout:

```
$ ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py
main fb2b66d8:                            42 passed
main with only the test change:           2 failed, 40 passed
this commit:                              42 passed
this commit with the code files of main:  2 failed, 40 passed
```

The failing tests are `TC_90_AppVM.test_003_template_change_running` and `TC_00_DispVM.test_007_template_change`. black, pylint (10.00/10) and mypy pass on `main` and on this commit. Both full `./run-tests` runs had the same 14 failures and 36 errors, in storage pool tests. Run in a Fedora 41 container with Python 3.13.9.

## The change (for reference; one commit, 3 files, +39 -6)

- `qubes/vm/appvm.py`: `defer_template_change()` sets `active_template` to the old template from a `property-pre-set:template` handler, when the qube isn't halted and `active_template` is still default. `template_changed()` keeps only the "changed back to the template in use" branch.
- `qubes/vm/dispvm.py`: DispVM's existing `pre-set` handler calls the same helper after its `auto_cleanup` refusal.
- `qubes/tests/vm/appvm.py`: the shared `defer_tpl` helper checks that an extension-style handler sees the old template as `active_template`.

## For the writer

- Layout: the visible quoted paragraphs and the limitation sentence above (no other visible sentences). Then the bold spoiler `<details><summary><strong>Testing and verification</strong></summary>` with the quoted verification paragraph and at most three short new sentences (reverted run, normal use, not covered), plus the PROOF_URL link. Then the three plain folds. Then the line `Fixes QubesOS/qubes-issues#11418`.
- Don't write an AI-disclosure line: the lane adds it.
- Don't mention the review discussion or the extensions.
