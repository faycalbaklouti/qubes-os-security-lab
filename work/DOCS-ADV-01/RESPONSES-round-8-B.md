# Round 8, part B: answers (05-HIGH, 05-MEDIUM, 06-MEDIUM)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:00 to 22:30 UTC. All three critics answered.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra | 05-MEDIUM: "`test_invariants.py` reproduces the missing timer in a repeatable way, before and after a fix." | Fixed: "reproduces the missing timer on stock code, in a repeatable way, for loaded and for copied rules." `test_2_firewall_expire_timer_dropped_on_load_and_clone` asserts `events_fired == []` on stock code; the before and after result below it belongs to the historical test `test_02_h05a_02_...`, which the page keeps separate. 04-HIGH had the same wording for its test and is fixed the same way. |
| 2 | GPT 6.3 Astra | 05-MEDIUM: "It also finds any `firewall.xml` file that contains `<property name="expire">`" overstates the search. | Fixed: "It also searches the files `/var/lib/qubes/appvms/*/firewall.xml` for `name="expire"`:" Below the check: "No match in the file search doesn't rule out temporary rules that exist only in memory or in other qube directories." The command is `grep -rn 'name="expire"' /var/lib/qubes/appvms/*/firewall.xml 2>/dev/null`. |
| 3 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 05-HIGH: "This repository does not record which models found, tested and patched this issue", though the #198 proof notes record models. | Fixed: "The [proof notes] of the second series name the models of its tests and their review. This repository does not record which models found the issue, ran the first series and wrote the patch." The proof notes say "Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon." |

## Non-blocking points

- GPT, 05-HIGH, "all 5 seconds of test audio": now "almost all of the 5 seconds" (881,856 and 881,852 of 882,000 bytes in Trace 57).
- GPT, 05-HIGH, "Devices widget": now "Devices Widget" in all three places.
- GPT, "No fixed package exists yet" and "No package contains them yet": now "No official update contains the fix yet" (05-HIGH, 05-MEDIUM) and "No official update contains them yet" (05-HIGH).
- GPT, 05-HIGH, "usually assigned": now "If the sound card is assigned to that qube, its mixer is there as well."
- GPT, 05-MEDIUM lead and step 1, "This happens when" and "By the code": now "... keeps that access after it should have ended. The trigger is a restart of the Qubes daemon `qubesd` before the temporary firewall rule expires. The code suggests that a reboot has the same effect ..." (the reboot sentence in both places).
- Carbon, 05-MEDIUM, "It restarted `qubesd`": now "The test restarted `qubesd` ...".
- GPT, 05-MEDIUM, `qvm-firewall --reload` without saying what it does: now "save the rules again with the commands above, which also schedules the expiration again. `qvm-firewall --reload <vm>` only pushes the rules that have not expired to `sys-firewall`, so it helps only after the temporary rule has expired." qubes-core-admin `v4.3.53`: `vm_firewall_reload()` only fires `firewall-changed`, `qdb_entries()` skips expired rules, and only `save()` sets the timer.
- GPT and Neon, 05-MEDIUM model line: now "The [proof folder of the pull request] names Gemini 4 Carbon for the finding, and the models that verified, wrote and tested the pull request." (proof README model line).
- GPT, 05-MEDIUM, "The proof covers this bug together with other bugs ...": kept. It names the other bugs, so a reader knows why `qmemman` and the app icons appear on a firewall page; it is one sentence of 30 words.
- GPT, 06-MEDIUM, "the Linux kernel packages of dom0": now "installed in dom0".
- GPT, Neon and Carbon, 06-MEDIUM, ChangeLog links and consistent versions: Linux 7.3.9 and 6.12.122 are now linked to their kernel.org ChangeLogs. Versions in the two paragraphs are plain text, and the `current` sentence says "affected kernels in all three series, such as 6.18.64-1".
- Carbon, 06-MEDIUM, only `6.18.66-2` named as lacking XSA-547: now "only XSA-546 was applied in the three QSB-129 packages, so a net qube on any of them, such as `6.18.66-2`, still has the hash cache panic." qubes-linux-kernel: `ecc0558` (7.3.7-2), `d5af5f4` (6.12.120-2) and `57f9b7d` (6.18.66-2) apply only the XSA-544 and XSA-546 patches; the XSA-547 fix first appears in Linux 7.3.9 and 6.12.122 (ChangeLog-7.3.8 and -6.12.121 lack it).
- Neon, 06-MEDIUM, `kernel-6.18.64-1...` in "At a glance": now "The live test ran `6.18.64-1.qubes.fc41.x86_64` in a test net qube."
- Neon, heavy subjects: 06-MEDIUM "If a net qube runs a kernel from its own distribution, ..., it needs ..."; "`xenvif_mcast_add()` and `xenvif_mcast_del()` add and remove multicast addresses. They change ..."; 05-HIGH "A `poll()` check would not help, even at the top of `send_rec_data()`. It cannot run until the qube drains the vchan ring."
- Neon, 06-MEDIUM W11 on the three default net qubes: kept; the three names are what a reader checks.
- Neon, 05-HIGH, the inline link to qubes-issues#8887: now reference style.
- Carbon, 05-HIGH, the heading "... blocks it": now "### A reader that stalls before the detach blocks `pacat-simple-vchan`".
- GPT, 06-MEDIUM, "That puts the defects inside the Qubes threat model": kept. The sentence classifies the code paths, and the next sentence already says that the live test showed only the multicast race; QSB-129 itself says the backend could be compromised.
