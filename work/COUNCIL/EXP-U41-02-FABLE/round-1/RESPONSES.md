# Responses to council round 1 (plan), EXP-U41-02-FABLE

Written by Claude Opus 5.5 (refusal fallback; this lane is configured for Claude Fable 5.2, which declined these turns).

Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. The Fable 5.2 file holds only its opening line and no sections, so it counts as not done. The spare critic (Gemini 4 Carbon) is answered below once it arrives.

## GPT 6.3 Astra

Blocking

1. Reset test does not isolate the reset fix. Accepted. The reset cleanup becomes patch 1 of 3, so the arm with only patch 1 shows it while the clear request is still broken. The new probe measures right after the VF goes down, and again after unbind plus FLR, before any rebind. igbvf sends no clear request then: igbvf_set_rx_mode() runs only from igbvf_configure() on open, and igbvf_down() only resets the VF. The observable is that the PF gets its own frames back and that the register dump no longer shows the VF's entries. The rebind probe stays as a combined check.
2. Claims exceed the evidence. Accepted. The texts say that on QEMU's emulated 82576 the VF kept receiving frames for its old filters after a reset and a rebind. The consequence for a later tenant is stated separately, as a possibility that two tenants were not used to show. No claim about I350 or 82576 silicon. The texts separate the register write that moves RAR[0] to the VF's pool, which is defined by the datasheet, from delivery of one frame to two pools, which was seen only on QEMU.
3. Build coverage below netdev's minimum. Accepted. allmodconfig and allyesconfig builds with W=1, before and after, on Intel's fixes tree (net-queue dev-queue), plus git apply checks on net and mainline. aws3, aws4 and e2e1 all answered CAPACITY WAIT at 17:34 UTC. The full builds run when one has room (a monitor re-checks every 10 minutes); if none frees up before the texts are final, the texts name exactly the builds that ran. No selftest covers igb SR-IOV filters; the texts say so. Reproduction needed no kernel changes or error injection; the texts say so.
4. Disclosure plan contradicts the kernel's security process. Accepted. "Publish after the fix lands" is removed. The mail and commit messages carry no reproducer or commands. The public proof folder holds the patches, build and checkpatch logs, the results table and the regression traces. The reproducer and its traces go into a separate folder for the maintainers only. The conflict with the workspace's zero-embargo rule is put to the user in the queue item; the lane decides nothing beyond keeping the reproducer out of the public folder until then.
5. Automated mail handoff conflicts with coding-assistants.rst step 9. Accepted. Step 9 says the assistant must "leave the result to the reporter for review (the assistant must never send anything itself)". The queue item asks for the user to review and send the series, and says a judge must not send it unless the user decides otherwise.

Non-blocking

- Fixes tags from history: done. Patch 1 (reset) and patch 3 (ownership) fix 4827cc37796a ("igb/igbvf: Add VF MAC filter request capabilities", v4.12); patch 3 also 872f923c5b38 ("igb: Allow filters to be added for the local MAC address", v4.18), which made a filter for an in-use address reuse that entry; patch 2 (clear) fixes 584af82154f5 ("igb: Fix removal of unicast MAC filters of VFs", v5.16).
- CLR keeps the admin policy: accepted. Only is_valid_ether_addr() moves into the ADD case; the admin-MAC check stays before the switch as 584af82154f5 put it. The legitimate-filter probe deletes one of two filters and checks that the other still works.
- B1 trade-off: accepted. The commit message says the check also applies to trusted VFs and why.
- B1 uses the complete ownership information: accepted. The check scans every entry of adapter->mac_table up to rar_entry_count, including the reserved VF primary entries, in the VF path, before a list slot is taken. No new table; the generic helper is untouched.
- C: accepted. One helper holds today's clear loop and calls igb_del_mac_filter(); both callers run in igb_msg_task() under vfs_lock, and the texts claim only that.
- D2: accepted; recipients come from get_maintainer.pl on the finished patches.
- Stable: accepted. The cover letter says the fixes are candidates for stable. The RFC mail itself carries no Cc: stable trailer, so that git send-email doesn't copy the RFC to stable@; the maintainer who takes it over adds the trailer.
- Opening, persistence wording, mitigation wording, self-contained texts, retained checks: accepted as proposed.

CHOICE (A2, B1, C, D2, reset first): adopted.

## Gemini 4 Neon

Blocking

1. B1 leaves the VF's primary MAC (info == 0) open; switch to B3. Rejected, with evidence. No Intel driver checks who owns a VF's primary MAC: ixgbe_set_vf_mac() adds an entry for any valid address, and ixgbe_add_mac_filter() only ever takes a free entry, so a VF filter there never overwrites another function's entry. igb lets a VF without an admin MAC choose its MAC since 4ae196dfd61d (2009), and the documented control, a MAC set by the host for the VF, blocks both paths. The primary-MAC path writes the VF's own reserved entry and never rewrites the PF's entry. Its effect depends on how the silicon treats a frame that matches two entries, which was seen only on QEMU. B3 would also need the stale reserved entry after FLR handled (point 3), widening the series. Instead: probe P4 measures the primary-MAC case alone on every arm; the texts claim only what patch 3 changes; the cover letter asks the maintainers whether the PF should also refuse a primary MAC that another function uses. The requested split between the register write (silicon) and dual delivery (QEMU only) is accepted.
2. Patch 3 design details. Accepted: scan all rar_entry_count entries; skip unused entries and the VF's own; check before a vf_macs slot is taken (probe P9 shows no slot leak); a dev_warn worded like the file's other refusals. Not accepted: (a) an IGB_MAC_STATE_SRC_ADDR exclusion, because source-address entries are only created through igb_add_mac_steering_filter(), which returns -EOPNOTSUPP on anything but i210, and i210 has no SR-IOV; (b) -EADDRINUSE or -EPERM, because the file returns -EINVAL for its other VF refusals ("administratively denied") and the VF sees only a NACK either way; (c) restricting igb_mac_entry_can_be_used() to steering filters, because that changes the PF's own unicast sync and the i210 steering path beyond the bug, the trust boundary is the VF mailbox, and GPT asked to leave the shared helper alone. Fixes tags: 4827cc37796a and 872f923c5b38 (4ae196dfd61d doesn't apply, the primary-MAC path is unchanged).
3. Stale primary entry after FLR. Partly accepted: igb_vf_reset() calls the clear helper before igb_set_rx_mode(), so the freed entries are free when the PF re-syncs its unicast list. The stale reserved entry stays as it is today. It mattered for B3, which isn't adopted; under B1 it only means a filter for a reset VF's old address is refused until that VF's next reset message rewrites its entry (igb_vf_reset_msg() calls igb_set_vf_mac()). Probe P10 checks that another VF can still take the old address as its primary MAC.
4. Default embargo contradicts the zero-embargo rule. Accepted as escalation: no default embargo of the proof folder. The public folder can go out now; only the reproducer is kept out of it, and the queue item puts the conflict between security-bugs.rst and the zero-embargo rule to the user.
5. AI disclosure in every patch. Accepted. Each commit message states discovery (an AI code review agent), validation (QEMU's emulated 82576, unmodified kernels, no error injection) and testing (the arms; emulated hardware only). Below `---` in each patch: written by an AI coding assistant, no Signed-off-by and why, a request to take it over. The cover letter carries the Models used line, taken from the lane and council records.
6. Probes undefined or missing. Accepted. Explicit probes, each with its observable: P0 baseline; P1 VF filter for the PF's MAC; P2 VF filter for a PF secondary address (PF macvlan) and for VF1's secondary filter; P3 VF filter for VF1's primary MAC; P4 VF primary MAC set to the PF's and VF1's address (unchanged, reported); P5 legitimate filters, add two and delete one; P6 reset alone (VF down; unbind plus FLR), measured before any rebind; P7 rebind; P8 admin MAC: untrusted filter refused, reset without denial warnings, trust on, add, trust off, reset drops the filter; P9 twenty refused requests, then a legitimate filter still works; P10 VF1 takes VF0's old MAC as primary after VF0's FLR; regression: IP ping in separate network namespaces between the peer, PF, VF0 and VF1, plus a PF macvlan.

Non-blocking

- Only the validity check moves: accepted (as GPT's point).
- Reverse Christmas tree, W=1 with CONFIG_PCI_IOV=n, --base, checkpatch --strict on the formatted files: accepted.
- No kernel changes or error injection stated; why no Cc: stable: accepted (see GPT's stable point).
- Grounds lead with the host losing its unicast; dual delivery qualified as QEMU only: accepted.
- D0 points on PLAN.md wording: noted. The texts are written fresh under D0 and carry no internal identifiers.

CHOICE (B3 plus the helper change plus FLR primary clearing): not adopted, see points 1 to 3; A2, C and D2 adopted.

## Gemini 4 Carbon (spare)

Pending at the time of writing; answered below when it arrives.
