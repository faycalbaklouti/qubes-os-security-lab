# Council RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1, round 1 (prose, Nio692001/qubes-bsd-guests), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 45 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1/round-1/cut-body.md` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I confirmed on Qubes OS 4.3.2 that in both tester drops (8.0.1-1 and 8.0.2-1), `syspatch -l` lists no installed patch and `syspatch -c` offers 015_libcasr." WITH "On Qubes OS 4.3.2, both tester drops (8.0.1-1 and 8.0.2-1) list no installed patches under `syspatch -l`. `syspatch -c` offers 015_libcasr."
- REPLACE "I didn't show that a forged answer gives control of a program, and I didn't write an exploit." WITH "I didn't demonstrate control of a program through a forged answer or write an exploit."
- REPLACE "That holds for the drop 1 Xen kernel, but not for the base system of either drop." WITH "That's true of the drop 1 Xen kernel, but neither drop's base system."
- REPLACE "So on a default dom0, the template never tells dom0 that updates are waiting." WITH "By default, the template never notifies dom0 of pending updates."
- REPLACE "This affects a networked qube based on the template as shipped, until someone updates the template." WITH "Networked qubes based on the shipped template are affected until it's updated."
- REPLACE "Workaround: update the template once after installing it, then restart its qubes. To update it, select it by hand in the Qubes Update tool, or run `syspatch` as root in the template." WITH "Workaround: after installation, manually select the template in the Qubes Update tool or run `syspatch` as root in the template. Then restart its qubes."
- REPLACE "The first command prints no patch and the service key can't be read." WITH "`syspatch -l` prints nothing and the service key is unreadable."
- REPLACE "I think the check should start unless dom0 turns the service off, as the Linux agent does." WITH "The check should start unless dom0 disables it, as in the Linux agent."
- REPLACE "Shipping the base with the patches applied would also close the gap for new installs." WITH "Shipping a patched base would also protect new installs."
- REPLACE "Updating works on drop 1: the template's updater installed all 35 patches." WITH "On drop 1, the template's updater installed all 35 patches."
- REPLACE "But `qubes-img-rgba` and `qubes-set-monitor-layout` are statically linked, and they kept the old resolver code." WITH "But the statically linked `qubes-img-rgba` and `qubes-set-monitor-layout` kept the old resolver code."
- REPLACE "I'm filing this publicly because private vulnerability reporting is off for this repository, SECURITY.md names no other contact, and OpenBSD's errata already describe the bugs." WITH "I'm reporting this publicly because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents the bugs in its errata."
- REPLACE "I ran these on Qubes OS 4.3.2 with the drop 2 template as shipped, first inside the template as root and then in dom0." WITH "On Qubes OS 4.3.2, I ran these as root in the unmodified drop 2 template, then in dom0."
- REPLACE "I didn't check the dom0 update widget on screen, and I didn't run the updater on drop 2." WITH "I didn't check the dom0 update widget on screen or run the updater on drop 2."

### Reader

1. Both OpenBSD 8.0 tester images ship without userland security fixes that the README suggests are included. The automatic update check also stays off by default, so users get no warning that patches are available.

2. Users of networked qubes based on either image run an outdated DNS resolver. A malicious net qube or network attacker could attempt to exploit a known buffer overflow through forged DNS answers. The reporter didn't demonstrate control of an affected program.

3. There’s no patch yet. The reporter proposes enabling update checks unless dom0 explicitly disables them and shipping a patched base system.

4. Treating a missing service key as enabled matches the Linux agent and an existing OpenBSD service. Shipping a patched base would protect new installations before their first update.

5. I’d check that the update check runs by default, respects an explicit disable, and reports pending updates to dom0. I’d also check that both images include the advertised errata and that the two statically linked programs were rebuilt against the patched libc.

6. I would have skimmed these sentences:
   - “I'm reporting this publicly because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents the bugs in its errata.”
   - “Written with AI assistance: the AI found the problems, ran the tests on Qubes OS 4.3.2 and wrote this text.”
   - “No person re-ran the steps by hand.”

7. There’s no “Testing and verification” section. I’d open “Decisive lines” to check the evidence for the missing patches, the absent update notice, and the claim that the statically linked programs retain the old resolver after updating.
