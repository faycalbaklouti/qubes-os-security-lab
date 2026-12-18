# Responses, plan round 2 (critic openai/gpt-6.3-astra), written by Claude Opus 5.5

## BLOCKING

1. Negative libvirt lookups aren't cached. **Accepted, and checked against the base. No code change.** You're right that `libvirt_domain` returns None on `VIR_ERR_NO_DOMAIN` without caching, so `is_running()` asks libvirt again on every call for a net qube libvirt doesn't know (qubesvm.py:1185-1193, 3077-3079). My "the first probe caches it" was wrong for that case. A scratch run in the CI container (uncommitted, `work/r1044/scratch-window.py`, logs in `work/r1044/unit/scratch-*`) used that case: the old default net qube unknown to libvirt, a second lookup that raises `libvirtError`, the paused qube `test-alt-dvm` first in the loop and `test-dvm` second, halted or running:

   | Tree | Second qube | Result | Default after | Paused qube's `deferred-netvm-original` |
   |---|---|---|---|---|
   | main fb2b66d8 | halted | libvirtError | netvm2 (stored) | netvm1 |
   | main fb2b66d8 | running | libvirtError | netvm2 (stored) | netvm1 |
   | this branch | halted | libvirtError | netvm1 (refused) | netvm1 |
   | this branch | running | libvirtError | netvm1 (refused) | netvm1 |

   On main the second lookup is main's own `oldvalue.is_running()` in `on_property_set_netvm()`, which runs for every qube in the set loop. So main stores the new default and then breaks the loop for the remaining qubes. On this branch the second lookup is the pre-set probe, so the change is refused before it's stored. The paused qube keeps the deferred feature in both. On this branch it names the unchanged net qube, so resuming reattaches the qube there and no firewall entry changes (#1044 moves that write to the set handler). The probe therefore adds no failure that main doesn't already have in the same window. It makes the change fail earlier, before anything is stored. It stays because test_148 needs it.

2. F1 must show that the second client's entries come from this operation. **Accepted** (live plan, F1). Before F1, the old net qube A restarts, so its QubesDB holds entries only for qubes running behind it. Both clients' A entries are recorded before the change. c1 sorts before c2 and shares S's address, so the loop reaches it first. The journal must show the failing call: on the previous package, the traceback through `reload_firewall_for_vm()` into `is_running()`; on the new package, the warning on c1's log with the libvirt error. c2's entries must be absent before and drop-only after, with the default compared in qubesd and in qubes.xml. If F1 can't be completed with both packages, the revision is held.

3. The test didn't establish the firewall result. **Accepted, done** on tree 3d32d322. test_213 now compares all of the second qube's entries in netvm1 with `{base: "", base + "/policy": "drop"}`, the reload marker included. With `attach_network` autospecced, it requires `attach.assert_has_calls([mock.call(self.appvm_alt), mock.call(self.appvm)])`. The lines came from our own tests, with no check weakened. test_147 drops the unneeded `update_qdb_netvm_entries` patch, two identical assertions share one dict, test_148 and test_181's two `qubesdb.Error` patches fit on one line each, and test_181 uses `self.nonetvm` directly. style-check shape: 120 test code lines for 36 non-test lines (WARN, under the limit). Arms in the CI container: the branch passes (19 passed, 1 skipped). With c99659fd's fix only test_213 fails, on the `libvirtError` raised by the template's `is_running()`. With main's code test_213 fails ("no logs of level WARNING"), and so do test_147 and test_181.

4. The live plan changed shared host state without restoring it. **Accepted** (live plan, Safety). The run lists every qube that inherits the default first, and stops unless each one outside the test set is halted. Before any change it records the default in qubesd and in qubes.xml, and the active and enabled state of libvirtd, virtxend and their sockets. An EXIT trap restores all of them, and they are checked again next to `rpm -V` before the lock is released. It runs on perf2bm, a bare-metal test machine. Only dom0 runs there now, its lock is free and its dom0 runs without KSM. aws3, aws4 and e2e1 don't answer.

## NON-BLOCKING

1. Keep the helper and the two named exceptions, no catch in callers; `OSError` and `reload_connected_ips()` stay out. **Accepted.**
2. Keep test_213 beside the application tests and record the distinct failures. **Accepted**: done above.
3. "The qube's handler reaches the attach, and the loop goes on" promises too much. **Accepted**: the new wording is "A failed shared-address check no longer stops the handler before it can attach the qube." The docstring keeps the reason for going on ("so the shutdown or netvm change goes on: the netvm may be stopping too"). It also keeps naming the two errors, because a reader of a QubesDB writer needs to see why libvirt is caught.
4. Success-path wording under the failure heading. **Accepted**: "If the write succeeds, the old net qube keeps the drop-all rules after the client resumes."
5. "Down well under a minute" is a plan, not an observation. **Accepted**: the run records how long libvirt is unavailable.
6. The sentence must lead with the firewall behaviour. **Accepted**: it leads with the behaviour, and the #1044 discussion goes into a reference line. The body is regenerated from the final diff and FACTS.md, with the bold Testing and verification fold first.

`git diff --shortstat fb2b66d8`: round 1 tree 4b5a8b25 3 files changed, 229 insertions(+), 5 deletions(-); now tree 3d32d322 3 files changed, 227 insertions(+), 5 deletions(-) (corrected after round 3 started; round 3's inputs keep the first figure, 225).
