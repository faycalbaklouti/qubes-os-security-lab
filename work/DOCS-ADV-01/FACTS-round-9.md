# DOCS-ADV-01: sources for the facts used in the fixes after round 8

This adds to `FACTS-round-8.md`, whose sources still apply. Collected on 15 December 2026 between 22:00 and 22:30 UTC; each item quotes the source.

## 1. Unit tests (04-HIGH, 05-MEDIUM)

`reproducers/H05A-01-to-05-core-admin-firewall-and-devices/test_invariants.py` asserts the defects on stock code:

```
107:    def test_1_dispvm_firewall_persistence_backup_and_preload(self):
144:        self.assertFalse(k2_named.has_firewall())
193:    def test_2_firewall_expire_timer_dropped_on_load_and_clone(self):
225:            self.assertEqual(events_fired, [])
234:            self.assertEqual(api_out, "action=drop\n")
```

The historical before and after result (`test_02_h05a_02_firewall_expire_timer_rescheduled_on_load_and_clone`, `rc=1` then `rc=0`) is from `patches/third-pass/verification.log`, as the page says.

## 2. Stock `qvm-firewall --reload` and the 05-MEDIUM self-check

qubes-core-admin tag `v4.3.53`:

```
qubes/api/admin.py:
    async def vm_firewall_reload(self):
        self.enforce(not self.arg)
        self.fire_event_for_permission()
        self.dest.fire_event("firewall-changed")

qubes/vm/mix/net.py:
    @qubes.events.handler("firewall-changed")
    def on_firewall_changed(self, event, **kwargs):
        if self.is_running() and self.netvm:
            self.netvm.reload_firewall_for_vm(self)

qubes/firewall.py, Firewall.qdb_entries():
        for ruleno, rule in zip(itertools.count(), self.rules):
            if rule.expire and rule.expire.expired:
                continue
```

Only `Firewall.save()` schedules the expiration timer (`FACTS-round-8.md` section 3). The search in the 05-MEDIUM check block is `grep -rn 'name="expire"' /var/lib/qubes/appvms/*/firewall.xml 2>/dev/null`.

## 3. XSA-547 in the QSB-129 kernels (06-MEDIUM)

qubes-linux-kernel, `git log` of the three branches:

```
main:        e5a69ec version 7.3.7-2   <- ecc0558 Apply XSA-546 patch, 1cf3049 Apply XSA-544 patches
             0353219 Update to kernel-7.3.9 (14 Dec), then 0e2a15b and 18a5b15 revert the XSA-546 and XSA-544 patches
stable-6.12: 546581e version 6.12.120-2 <- d5af5f4 Apply XSA-546 patch, b9ba930 Apply XSA-544 patches
             b3bb98c Update to kernel-6.12.122, then reverts of both patches
stable-6.18: 7331747 version 6.18.66-2 <- 57f9b7d Apply XSA-546 patch, 0cc679f Apply XSA-544 patches
             5545bd8 Update to kernel-6.18.68, then reverts of both patches
```

No branch has an XSA-547 patch. kernel.org ChangeLog-7.3.8 and ChangeLog-6.12.121 do not contain the XSA-547 subject; ChangeLog-7.3.9 and ChangeLog-6.12.122 do (`FACTS-round-8.md` section 2).

## 4. Other sources

- `verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md` line 12: `| XSA-543 (CVE-2026-142564) HVM grant unmap RO/RW type | a1bb3efd35 / e1ceabe19e | 11327-01 (M5-02), retracted 00c | ...`; line 5: "XSA-542, 543 and 548-550 credit "an automated scan run by AMD"". The patch index row of `11327-01` names only the Qubes package `v4.19.6-7` and `0510-xsa543.patch`.
- `verification/verified-patches/expansion/coverage-ledgers/e5-forum-guides-23topics-report.md` line 23: "Both Round-1 adversarial reviews — `anthropic/claude-fable-5-2` (`verify-fable-e5/review.md`, findings `F1`–`F8`) and `google/gemini-4-carbon` (`verify-carbon-e5/review.md`) — have been integrated in full".
- `proofs/QubesOS__qubes-core-admin__1000-r2/README.md`: "Disposables that were created before the fix stay as they are, so set their rules again as well."
- `proofs/QubesOS__qubes-gui-daemon__198/README.md` line 64: "Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon."
- `proofs/QubesOS__qubes-core-admin__999/README.md` line 192: "Models used: finding by Gemini 4 Carbon, verification by Kimi K3, Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2 (...), code review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, ...".
- `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py` lines 40 to 48: the C2B fixture has `icmp`, `gre` and `unknown 41` lines only. The `11321` patch tests `icmpv6` in `conntrack_drop()` and `is_blocked()`.
- Trace 23 (in the old 00a page): "`sys-usb` ... directly read `sys-net`'s marker (`0x13572468deadbeef`) through its stale physical address `0xfeff0000`".
- Trace 57, as the folder-01 README quotes it: "In two runs it received 881,856 B and 881,852 B of `0x5A` PCM audio that was played after the detach, 5.00 s each." Real-time speed is 176,400 B/s, so 5 s is 882,000 B.
- Old 04-HIGH page: "Old backups that were made before patching and lack `firewall.xml` are not repaired afterwards."
