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
