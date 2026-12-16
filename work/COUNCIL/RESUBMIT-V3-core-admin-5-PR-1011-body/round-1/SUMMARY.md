# Council RESUBMIT-V3-core-admin-5-PR-1011-body, round 1 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 38 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1011-body/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When two qubes on the same net qube have the same IP address, the second one to start takes over the firewall rules for that address. The net qube keeps those rules in QubesDB by IP address, so the qube that was already running loses the rules set for it." WITH "Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that address. The net qube stores rules by IP in QubesDB."
- REPLACE "A typical case is a clone that kept the original's manually set IP." WITH "A clone typically keeps the original's manually set IP."
- REPLACE "With this change, qubesd refuses to start a qube while another qube on the same net qube, one that isn't halted, has one of its IPv4 or IPv6 addresses." WITH "qubesd now refuses to start a qube if another qube on the same net qube has a matching IPv4 or IPv6 address and isn't halted."
- REPLACE "Halted qubes may still share an address, and a clone still copies a manually set IP." WITH "Halted qubes may still share an address."
- REPLACE "This also stops a second disposable from using the same manually set IP while one runs, and that includes the refill of a preloaded disposable." WITH "This also blocks a second disposable with the same manually set IP while the first runs, including preloaded disposable refills."
- REPLACE "The check runs at start only. Two qubes started at the same moment can both pass it, and changing a running qube's IP or net qube isn't checked." WITH "The check runs only at start. Simultaneous starts can both pass, and later changes to a running qube's IP or net qube go unchecked."
- REPLACE "I ran this on a bare-metal Qubes OS 4.3.2 machine with qubes-core-dom0 4.3.53 rebuilt with the change, and ran the signed package before and after it." WITH "On bare-metal Qubes OS 4.3.2, I tested a patched rebuild of qubes-core-dom0 4.3.53 and the signed package before and after it."
- REPLACE "With the signed package, the clone of a running qube starts and the firewall rule for the shared address becomes the clone's `accept`." WITH "With the signed package, the clone starts alongside the original and replaces the shared address's firewall rule with `accept`."
- REPLACE "Normal use still works: the clone starts once the original is halted, a clone with an automatic IP runs beside the original, and the same IP behind another net qube runs at the same time." WITH "The clone starts once the original halts. Both can run together if the clone has an automatic IP or uses the same IP on another net qube."
- REPLACE "I didn't run a build of main live, because qubesd from main doesn't keep running on the libvirt of 4.3.2, but the unit test fails on main's code and passes with the fix." WITH "I couldn't test main live because its qubesd won't stay running with 4.3.2's libvirt. The unit test fails on main and passes with the fix."

### Reader

1. The PR prevents a second qube from overwriting a running qube's firewall rules when both use the same IP on the same net qube. It catches conflicts at startup but leaves simultaneous starts and changes to running qubes unchecked.

2. Users who run a qube alongside a clone that inherited its manually set IP can lose the original qube's firewall rules. The same conflict can occur between disposables.

3. `qubesd` refuses to start a qube if another non-halted qube on the same net qube has a matching IPv4 or IPv6 address. Halted qubes can still share addresses.

4. The net qube stores firewall rules by IP in QubesDB, so two qubes sharing an address cannot have independent rules there. Checking at startup preserves the ability to configure duplicate addresses. Why the check is limited to startup is not stated.

5. I'd check whether simultaneous starts can be serialized, what happens when a preloaded disposable refill fails, and whether the IPv6 check covers all addresses the firewall uses. I'd also ask whether the remaining gaps warrant keeping the linked issue open.

6. “The error is "IP address already in use on <net qube>".”

   “Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.”

7. Yes. I'd want to see that the first qube's firewall rules remain intact after the rejected start, that the second qube can start once the first halts, and which disposable and IPv6 cases were tested.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1011-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This PR prevents a qube from starting if its NetVM already has that IP address in use. The check is scoped to the qube’s NetVM.

2. Users can start a qube with an IP address already in use on the same NetVM. The consequences are not stated.

3. It refuses to start the qube when its IP address conflicts with one already in use on its NetVM.

4. Not stated.

5. How does it determine whether an IP is in use? Does it handle simultaneous starts, allow the same IP on different NetVMs, and tell the user which qube has the conflicting address?

6. None.

7. Yes. I’d want to see a conflicting start rejected and a valid start succeed. No testing section is visible in the supplied text.
