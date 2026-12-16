# Council RESUBMIT-V3-core-admin-addon-whonix-PR-32-body, round 1 (prose, QubesOS/qubes-core-admin-addon-whonix), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r4.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 32 s |
| reader body-r4.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r4.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-addon-whonix-PR-32-body/round-1/cut-body-r4.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This affects every Qubes-Whonix user whose dom0 isn't set to UTC." WITH "This affects all Qubes-Whonix users with a non-UTC dom0."
- REPLACE "The feature is set when a qube is added or loaded, when its template changes, and when a new template sets `whonix-gw` or `whonix-ws`." WITH "The add-on sets it on qube creation, load or template change, and when a new template sets `whonix-gw` or `whonix-ws`."
- REPLACE "Inheritance lets an app qube return to local time when switched to a non-Whonix template. A per-qube setting would persist." WITH "Switching to a non-Whonix template restores local time because the app qube inherits the setting rather than storing it."
- REPLACE "`qvm-features <app qube> anon-timezone` prints nothing because the value is on the template." WITH "`qvm-features <app qube> anon-timezone` therefore prints nothing."
- REPLACE "I compared the shipped add-on 4.3.7 RPM with 4.3.7 plus this diff, which applies unchanged." WITH "I compared the stock 4.3.7 RPM with the same RPM rebuilt with this patch, which applies unchanged."
- REPLACE "With the stock RPM, an app qube on a clone of whonix-workstation-18 read `America/New_York`." WITH "On stock 4.3.7, an app qube using a whonix-workstation-18 clone read `America/New_York`."
- REPLACE "both after a qubesd restart and after `qubes.PostInstall` ran in it" WITH "after a qubesd restart and after `qubes.PostInstall`"

### Reader

1. Whonix uses UTC, but applications can still learn dom0’s timezone through QubesDB. The PR enables core-admin’s existing timezone privacy feature by default for Whonix qubes.

2. Applications in Whonix qubes can read the host’s timezone. This affects all Qubes-Whonix users whose dom0 timezone is not UTC.

3. The add-on sets `anon-timezone` on Whonix Gateway and Workstation templates and StandaloneVMs. App qubes and disposables inherit it. Existing installations get the setting at the next qubesd start, explicit choices are preserved, and Kicksecure is excluded.

4. Core-admin already knows how to omit the timezone entry. Setting the feature on templates lets app qubes follow their current template without retaining the Whonix setting after switching to a non-Whonix template.

5. I’d check that existing installations pick up the setting, newly installed templates get it without restarting qubesd, and explicit opt-outs survive reloads. I’d also check disposables, StandaloneVMs, template switches and the Kicksecure exclusion.

6. I skimmed these sentences:
   - “The add-on sets it on qube creation, load or template change, and when a new template sets `whonix-gw` or `whonix-ws`.”
   - “`qvm-features <app qube> anon-timezone` therefore prints nothing.”
   - “Written with AI assistance: AI models wrote the patch and this description and ran the tests in a Qubes OS 4.3.2 test VM, nothing was tested by hand, and the proof page lists the model for each step.”

7. Yes. I’d want to see that the timezone actually disappears from QubesDB inside a running Whonix qube, and which inheritance and opt-out cases were tested. The feature value alone wouldn’t establish that the privacy issue is fixed.
