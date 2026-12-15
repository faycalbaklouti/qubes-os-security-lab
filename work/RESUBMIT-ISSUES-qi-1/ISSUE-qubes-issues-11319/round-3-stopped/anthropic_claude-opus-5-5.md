BLOCKING: none

NON-BLOCKING:
- W7, T3: in "a ping from the qube still got replies after it had expired", "it" could mean the ping, the qube or the rule. | "I tested a 20-second rule on R4.3 with the stock package, and the qube still got ping replies after the rule had expired."
- T7, scope: in "After the restart, it doesn't remove the expired rule from sys-firewall", the rule had not yet expired when qubesd restarted (the trace lists it at `+17s` before the restart). The sentence reads as if qubesd skips a rule that was already expired at restart. The code is at v4.3.53 (`16d5a73`, which the `v4.3.53` tag object dereferences to), L528-L640: `load()` never schedules the timer, and only `save()` calls `call_later`. | "After the restart, it no longer removes the rule from sys-firewall when the rule expires, although `qvm-firewall` stops listing it."
- S1/T1 precision: "if qubesd restarts before then" makes the reader look back for "then". | "if qubesd restarts while the rule is still active."
- D4.1, how common, and SECURITY-WRITING.md s.3, where narrow scope gets an "Only" sentence: the grounds give the attacker, the boundary, the trigger and what was shown. They don't say plainly that only qubes the user has given a temporary rule are affected, and only during that rule's lifetime. | Change sentence 2 to: "Only qubes that the user gave such a rule are affected. Users add them with the "Allow full access for" option in Qube Settings or with `expire=` in `qvm-firewall`."
- Workaround: `qvm-firewall personal --reload` is the command a maintainer would reach for, because it doesn't change the rules. It is valid syntax: with no subcommand, `qvm_firewall.py` lists the rules and then calls `vm.firewall.reload()` (L139, L214-L217 on main). Right now it is marked "should", and that wording is correct. | Optional: run it once on the same setup. If the ping fails afterwards, make it the stated workaround and append its lines to the trace at a new permalink. If it isn't run, keep the current wording.
- Linked raw file: lines 1-2 of `traces/11-live-...txt` at `d99ad3f` contain "LIVE LAB: ... on AWS nested KVM" and the internal audit ID "TEST: H05A-02". The fold correctly starts at line 3, but the link shows both lines one click away, and AGENTS.md rule 5 says to strip internal audit IDs. | Link with a line anchor (`...txt#L3-L101`). If the tracker can carry a cleaned copy at a new commit without breaking the old permalink, link that copy instead.
- Checked and correct, no change needed:
  - The release line has the `qubes-core-dom0` version, as ISSUES.md s.1 and #11086 ask.
  - "qubesd restarts when a dom0 update installs a new `qubes-core-dom0`" holds: `rpm_spec/core-dom0.spec.in` L207 at v4.3.53 has `%systemd_postun_with_restart qubesd.service`.
  - The step 1 commands end in exactly accept-with-expiry followed by drop. `reset` writes a single `action=accept` rule (`qvm_firewall.py` L206-L209).
  - The Expected, Actual and fold lines match the trace verbatim.
  - The model line matches the `11319` entry in `RESUBMIT-ISSUES-qi-1/in/attribution.json` (finding by Gemini 4 Carbon, verification by Kimi K3, original title and body by Gemini 4 Neon) plus this council's critics.
  - No human has commented on #11319, #11318, #11321 or #11395, so no quoted text was changed.

CHOICE: A, as amended in rounds 1 and 2. It leads with the grounds and gives steps a maintainer can paste. Actual carries the decisive lines, and one fold holds the stock run. The fix is left to core-admin#999, whose own before/after runs already sit in its body. This follows ben-grande's steer that the PR carries the explanation (AGENTS.md 7d) and D3.1/D3.7 of the description skill. Option B would repeat the PR's evidence plus a stale post-fix run of an earlier PR version. Option C would keep code names and the untested reboot claim.

VERDICT: ready after the non-blocking changes
