# Round 9, part D: answers (folder 03-community-vpn-guides-leaks)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:50 to 23:00 UTC. All three critics answered. Gemini 4 Neon: ready.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra | VPN 02 sends DNS-qube users to section 8 of WORKAROUNDS.md, which tests a VPN qube. | Fixed: "Then test your own setup: a VPN qube with [WORKAROUNDS.md, section 8], a `sys-dns` qube with [section 21A]." Section 21A is "User-Created `sys-dns` Qube (`#13749`): Am I Affected, Fail-Closed Fix, and Verification". The old page had the same section-8-only link. |
| 2 | GPT 6.3 Astra | VPN 02: "The file needs no template edit" and "Place the file ... in the DNS qube" leave out the conditions of WORKAROUNDS 21A and 21B. | Fixed. Kill switch: "The file needs no template edit unless `custom-persist` is enabled, as [section 21B] of WORKAROUNDS.md says." (21B: "no template edit required unless `custom-persist` is enabled".) DNS qube: "If `sys-dns` is a named disposable, place it in its disposable template. If `custom-persist` is enabled, install it in `/etc/qubes/qubes-firewall.d/` of the template instead, as [section 21A] says." (21A step 2: "In `sys-dns` (or its DVM template if `sys-dns` is a named DisposableVM; if `custom-persist` is enabled, install in `/etc/qubes/qubes-firewall.d/` of the template instead)".) The old page had the unconditional wording too. |
| 3 | Gemini 4 Carbon | VPN README, 03-MEDIUM row: the lab test did not use a user-created proxy qube. | Fixed: "A compromised upstream net qube may be able to send packets into the tunnel of a VPN or proxy qube that you created. In a lab test, `sys-net` sent packets through `sys-firewall` into a dummy tunnel that the test had added there. A real VPN was not tested." Trace 13: "Create a benign dummy tunnel interface wg_test0 ... on sys-firewall", then pings from `sys-net`. |

## Non-blocking points

- GPT, VPN 01, "In one sentence" over multi-sentence cells: the column is now "What happens".
- GPT, VPN 03, the limits sentence: now "Those tests used a dummy tunnel, and no long-running test used a real WireGuard or OpenVPN tunnel. Interfaces that stay in group 0, such as some IPv6-only uplinks, are not covered, as described above." The old page: "dummy tunnel, group-0/IPv6-only nuances, no real WireGuard/OpenVPN production soak", and its section on coverage: "IPv6-only uplinks skipped by `setup-ip` ... can also remain group 0".
- GPT, Neon and Carbon, VPN README, "One live test also covered the WireGuard gateway": the WireGuard audit has two bare-metal runs (Trace 60 and Trace 63). Now "Live tests on bare metal also covered the WireGuard gateway `qubes-core-wg`."
- Neon and Carbon, VPN README model line, the first-pass review is not in `verification/adversarial-review/`: now "Each report in this folder names the models of its own review passes, and the second- and third-pass records are in the [review ledgers]." (`07-second-pass-hostile-review.md`, `08-third-pass-deep-hunt-ledger.md`; each of the three reports has its own model line.)
- Neon and Carbon, VPN README, the HIGH prefix of 02-HIGH unexplained: the cell now starts "The report keeps #35168 at HIGH, from the four-guide audit."
- Neon, VPN 02, "they don't corrupt": now "none of these bugs corrupts CPU memory or hijacks an instruction pointer".
- Neon, VPN 02, "allows the server IP only": now "allows only the server IP".
- Carbon, VPN 02, "Every other traffic result": now "Every other result".
- Neon and Carbon, VPN 01, the systemd cell: now "Write `Type=oneshot` with a capital `T`. Add `RequiresMountsFor=/rw`, because the script lives under `/rw/config`." The two command cells with three code spans stay; the commands are what the reader types.
- Carbon, VPN 01, view counts without a date: kept. The old page gives no date for those counts, and VPN 02 dates its own counts (9 December 2026).
- Neon, VPN README, `#13749` in plain words: kept short in the table; the cell links the report, whose first section says that the guide's DNS encryption silently does nothing on 4.2 and 4.3.
