# Council RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418, round 3 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 29 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Changing a running qube's template immediately changes its Whonix or Kicksecure tags and the policy rules that apply to it. The qube still uses its old template until the next boot." WITH "Changing a running qube's template changes its Whonix or Kicksecure tags and policy immediately, but the old template stays active until reboot."
- REPLACE "Switching a running Fedora qube to Whonix-Workstation gave it `anon-vm` and `sdwdate-gui-client` before reboot." WITH "The reverse switch gave the running Fedora qube `anon-vm` and `sdwdate-gui-client` before reboot."
- REPLACE "Its qubes.GetDate calls were refused, and its sdwdate-gui.ConnectCheck call to sys-whonix was allowed." WITH "Policy refused qubes.GetDate but allowed sdwdate-gui.ConnectCheck to sys-whonix."
- REPLACE "The qube loses its Whonix tags while it still runs Whonix, and step 6 gets the dom0 time:" WITH "The qube loses its Whonix tags while still running Whonix. Step 6 returns the dom0 time:"
- REPLACE "The extensions update the tags in their `property-set:template` handlers, which run before the qube records the old template as `active_template`:" WITH "The extensions' `property-set:template` handlers update the tags before the qube records the old template as `active_template`:"
- REPLACE "Related: #11372, which covers another code path (preloaded disposables)." WITH "Related: #11372 covers a different path for preloaded disposables."
- DELETE "Fix discussion: "
- REPLACE "The review there proposes deferring the tag update in the Whonix and Kicksecure extensions instead." WITH "The review proposes delaying tag updates in the Whonix and Kicksecure extensions instead."

### Reader

1. Qubes OS 4.4 lets users change a running qube's template without restarting it. The Whonix and Kicksecure extensions apply the new template's policy tags immediately, even though the qube is still running the old template.

2. Users who change a running qube's template can temporarily get the wrong RPC permissions. A Whonix-Workstation can read the dom0 clock, while a Fedora qube switched to Whonix gains access to `sdwdate-gui.ConnectCheck` before reboot.

3. QubesOS/qubes-core-admin#1041 records the old template before the extensions update their tags. The review proposes delaying the tag updates in the extensions instead.

4. The extensions already consult the active template, but their handlers run before `active_template` records the old one. Recording it earlier lets them see the template actually in use. The reason to prefer the alternative is not stated.

5. I'd check that both extensions retain the correct tags until shutdown, apply the new tags on the next boot, and handle multiple template changes before reboot. I'd also ask whether changing the event ordering in core-admin affects other extensions.

6. I would have skimmed these sentences:
   - “QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template.”
   - “Related: #11372 covers a different path for preloaded disposables.”
   - “Written with AI assistance: AI models found this bug, ran the steps on a Qubes OS 4.4 development install and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open “Tag events during the change, and the reverse case” to check the event ordering and the reverse switch. The visible trace already establishes the forward case.
