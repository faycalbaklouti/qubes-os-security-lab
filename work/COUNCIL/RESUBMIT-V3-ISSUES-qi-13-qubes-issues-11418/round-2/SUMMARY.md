# Council RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418, round 2 (prose, QubesOS/qubes-issues), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 31 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-13-qubes-issues-11418/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "If you change the template of a running qube, its Whonix or Kicksecure tags change immediately. The qube keeps running its old template until it boots again. Policy rules that match those tags therefore take effect while the old template is still running." WITH "Changing a running qube's template immediately changes its Whonix or Kicksecure tags and the policy rules that apply to it. The qube still uses its old template until the next boot."
- DELETE "This happens in both directions."
- REPLACE "I switched a running Whonix-Workstation to a Fedora template. It lost `anon-vm` and could then read the dom0 clock with qubes.GetDate, which policy refuses for Whonix-Workstations." WITH "Switching a running Whonix-Workstation to Fedora removed `anon-vm` and let it read the dom0 clock with qubes.GetDate, normally refused for Whonix-Workstations."
- REPLACE "I also switched a running Fedora qube to the Whonix-Workstation template. It got `anon-vm` and `sdwdate-gui-client` while still running Fedora." WITH "Switching a running Fedora qube to Whonix-Workstation gave it `anon-vm` and `sdwdate-gui-client` before reboot."
- DELETE "This affects administrators who switch a running qube between a Whonix or Kicksecure template and another template."
- REPLACE "Run the command from step 2 again." WITH "Repeat step 2."
- REPLACE "Step 6 prints `Request refused` like step 2, because the qube keeps `anon-vm` until it boots the new template." WITH "Step 6 prints `Request refused` because the qube keeps `anon-vm` until it boots the new template."
- REPLACE "QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the template that is in use." WITH "QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template."
- REPLACE "Workaround: shut the qube down before you change its template." WITH "Workaround: shut down the qube before changing its template."
- REPLACE "cc @ben-grande, since this is about deferred template changes." WITH "cc @ben-grande"

### Reader

1. Changing a running qube's template on Qubes OS 4.4 makes Whonix and Kicksecure policy tags follow the new template immediately. The qube continues running its old template until reboot, so the policy decisions no longer match what's running.

2. Users who change a running qube's template can lose or gain permissions before reboot. A Whonix-Workstation switched to Fedora can read the dom0 clock, while a Fedora qube switched to Whonix can connect to the sdwdate service in sys-whonix. Qubes OS 4.3 refuses the template change.

3. Not stated. The issue links to a fix discussion but doesn't describe the proposed change.

4. The expected behavior follows the existing rule that a deferred template change takes effect on the next boot. Why a particular implementation was chosen is not stated.

5. I'd check that both extensions retain the old tags until shutdown, apply the new ones on the next boot, and still handle template changes on stopped qubes correctly. I'd also check whether changing the template twice before reboot preserves the original running template's tags.

6. I skimmed these sentences:
   - “QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the active template.”
   - “Related: #11372, which covers another code path (preloaded disposables).”
   - “Written with AI assistance: AI models found this bug, ran the steps on a Qubes OS 4.4 development install and wrote this text, and nothing was checked by hand.”

7. There is no “Testing and verification” section. I'd open “Tag events during the change, and the reverse case” to check the event ordering and confirm the reverse case. The visible trace already establishes the Whonix-to-Fedora failure.
