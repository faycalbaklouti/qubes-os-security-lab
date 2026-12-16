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
