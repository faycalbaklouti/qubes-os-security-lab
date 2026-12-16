# Council RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1, round 2 (prose, Nio692001/qubes-bsd-guests), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 58 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-1-qubes-bsd-guests-1/round-2/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I confirmed on Qubes OS 4.3.2 that both tester drops (8.0.1-1 and 8.0.2-1) list no installed patches under `syspatch -l`." WITH "On Qubes OS 4.3.2, `syspatch -l` lists no installed patches on either tester drop (8.0.1-1 and 8.0.2-1)."
- REPLACE "That holds for the drop 1 Xen kernel, but not for the base system of either drop." WITH "That's true for the drop 1 Xen kernel but neither drop's base system."
- REPLACE "The template stays unpatched because its update check never runs. The check starts only when qubesdb has" WITH "The template stays unpatched because its update check requires"
- REPLACE "dom0 writes that service only to turn it off, and the Linux agent treats a missing service as on." WITH "dom0 writes the key only to disable the service. The Linux agent treats a missing key as enabled."
- REPLACE "Networked qubes based on the shipped template are affected until it's updated." WITH "Networked qubes using the shipped template are affected until it's updated."
- REPLACE "Workaround: after installation, manually select the template in the Qubes Update tool or run `syspatch` as root in the template. Then restart its qubes." WITH "Workaround: after installation, select the template in Qubes Update or run `syspatch` as root in it. Then restart its qubes."
- REPLACE "(a login shell, so /etc/profile sets the updates proxy)" WITH "(the login shell lets /etc/profile set the updates proxy)"
- REPLACE "The check should start unless dom0 disables it, as in the Linux agent." WITH "Like the Linux agent, the check should run unless dom0 disables it."
- REPLACE "On drop 1, the template's updater installed all 35 patches. But the statically linked" WITH "After the template's updater installed all 35 patches on drop 1, the statically linked"
- REPLACE "OpenBSD's patch for 015 says to rebuild statically linked programs after libc." WITH "OpenBSD's 015 patch says to rebuild static binaries after libc."
- REPLACE "I'm reporting this publicly because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents the bugs in its errata." WITH "This report is public because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents these bugs."
- REPLACE "I read the libc bound from the image files, not in a running qube." WITH "I checked the libc bound offline in the images."
- REPLACE "Full logs are on the [proof page]" WITH "Full logs: [proof page]"

### Reader

1. Both OpenBSD 8.0 tester images ship without the userland security fixes the README suggests they include. The update checker also misinterprets a missing service key, so users get no notice from dom0 that patches are available.

2. Networked qubes based on either image remain exposed to known OpenBSD bugs until the template is updated. A malicious net qube or an attacker on the network path could try to exploit the DNS resolver overflow. The report confirms the vulnerable code is present but doesn't demonstrate exploitation.

3. No fix has been written or tested. The report proposes enabling update checks unless dom0 explicitly disables them and shipping a patched base system.

4. dom0 normally leaves the service key absent. Treating absence as enabled matches the Linux agent and an existing OpenBSD service. Shipping a patched base would protect new installations before their first update.

5. I'd check that a missing key enables notifications, an explicit disable still works, and a successful update clears the notice. I'd also ask whether the image build will rebuild the two statically linked utilities against the patched libc.

6. I skimmed these sentences:

   > This report is public because private reporting is off, SECURITY.md lists no other contact, and OpenBSD already documents these bugs.

   > Written with AI assistance: the AI found the problems, ran the tests on Qubes OS 4.3.2 and wrote this text.

   > No person re-ran the steps by hand.

7. There's no “Testing and verification” section. I'd open “Decisive lines” to check the evidence that both images contain the old resolver code and that dom0 receives no update notice despite available patches.
