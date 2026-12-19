# Facts for two sentences of the PR description of QubesOS/qubes-core-admin#1047

The description as posted is in body.live.md. Everything else stays byte for byte.

## Piece 1: the second sentence of this list item (in the visible list "Our changes:")
Current item:
- AdminVM gets a read-only `virt_mode`, as Ben asked. Each read returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"), or an empty string if the read fails.

Keep the first sentence ("AdminVM gets a read-only `virt_mode`, as Ben asked.") as it is. Replace only the second one.
Facts for it:
- The value is the mode dom0's kernel reports in `/sys/hypervisor/guest_type`, lowercased ("pv" or "pvh").
- Ben's review of 19 Dec asked: "Cache the result." Now dom0's object keeps the first successful read; qubesd has one
  such object, so the file is read once per qubesd process. This is how AdminVM's start_time already keeps its value.
- dom0's mode can change only with a reboot, which restarts qubesd, so the kept value still follows the real mode.
- If the read fails, the value is an empty string and nothing is kept; the next read tries again.
Write one or two short sentences in the style of the other list items. Don't retell the review history.

## Piece 2: one sentence added at the end of the paragraph that begins "`qvm-prefs dom0 virt_mode` printed "pv"" (inside the Testing and verification fold), before the "([logs](...))" link
Facts (R4.4 nested lab, Qubes OS 4.4.1, Xen 4.22.0, PV dom0, one boot, 19 Dec; packages built from the PR head and from
this branch):
- A kernel audit watch on `/sys/hypervisor/guest_type` counted qubesd's opens over seven reads of dom0's virt_mode
  (five `qvm-prefs dom0 virt_mode`, one `admin.vm.property.Get`, one refused write): 7 with the previous head, 1 with
  this branch.
Past tense, plain, one sentence.
