# Council RESUBMIT-V3-core-admin-addon-whonix-PR-32, round 3 (prose, QubesOS/qubes-core-admin-addon-whonix), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 41 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-addon-whonix-PR-32/round-3/cut-body-r3.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "from QubesDB with `qubesdb-read /qubes-timezone`, even though Whonix keeps its clock in UTC." WITH "from QubesDB despite Whonix using UTC."
- REPLACE "core-admin leaves that entry out when the `anon-timezone` feature is set, but nothing sets the feature for Whonix qubes." WITH "core-admin omits the entry when `anon-timezone` is set, but nothing sets it for Whonix."
- REPLACE "This change sets `anon-timezone` on Whonix-Gateway and Whonix-Workstation qubes that have no template, which means templates and StandaloneVMs." WITH "The add-on now sets `anon-timezone` on Whonix-Gateway and Whonix-Workstation templates and StandaloneVMs."
- REPLACE "A value the user already set is kept, so" WITH "Existing values take precedence, so"
- REPLACE "Only template-less qubes get the feature so that an app qube switched to a non-Whonix template loses it and shows local time again. A per-qube feature would have stayed behind." WITH "Inheritance lets an app qube return to local time when switched to a non-Whonix template. A per-qube setting would persist."
- REPLACE "Because of this, `qvm-features <app qube> anon-timezone` prints nothing on an app qube, since the value lives on its template." WITH "`qvm-features <app qube> anon-timezone` prints nothing because the value is on the template."
- REPLACE "with its timezone set to America/New_York." WITH "set to America/New_York."
- REPLACE "after a qubesd restart and also after running `qubes.PostInstall` in it, and the read failed" WITH "both after a qubesd restart and after `qubes.PostInstall` ran in it. The read failed"
- REPLACE "Switching the app qube to a Fedora template brought local time back, the `''` opt-out survived a qubesd restart, a Kicksecure qube didn't get the feature, and on the Whonix-Gateway side Tor still bootstrapped to 100%." WITH "Switching the app qube to a Fedora template restored local time. The `''` opt-out survived a qubesd restart, Kicksecure got no feature, and Tor bootstrapped to 100% on Whonix-Gateway."

### Reader

1. The Whonix add-on leaves dom0's timezone visible to applications in Whonix qubes. This PR enables core-admin's existing timezone privacy feature by default for Whonix.

2. Applications can read dom0's timezone through QubesDB even though Whonix uses UTC. This affects Qubes-Whonix users whose dom0 timezone isn't UTC.

3. The add-on sets `anon-timezone` on Whonix Gateway and Workstation templates and StandaloneVMs. App qubes and disposables inherit it. Existing installations get the setting at the next qubesd start. Explicit settings take precedence, and Kicksecure is excluded.

4. Template inheritance lets an app qube return to local time when switched away from Whonix. Setting the feature directly on each app qube would leave it enabled after the switch.

5. I'd check that existing installations, newly installed templates, and disposables all lose the QubesDB entry. I'd also check that an explicit opt-out survives a qubesd restart and that switching to a non-Whonix template restores local time.

6. I would have skimmed these sentences:

   > The feature is set when a qube is added or loaded, when its template changes, and when a new template sets `whonix-gw` or `whonix-ws`.

   > `qvm-features <app qube> anon-timezone` prints nothing because the value is on the template.

   > Written with AI assistance: AI models wrote the patch and this description and ran the tests on a nested Qubes OS 4.3.2 lab, nothing was tested by hand, and the proof page lists the model for each step.

7. Yes. I'd want to see that the QubesDB entry actually disappears in a running Whonix qube and that the tests cover inheritance, opt-outs, and template changes.
