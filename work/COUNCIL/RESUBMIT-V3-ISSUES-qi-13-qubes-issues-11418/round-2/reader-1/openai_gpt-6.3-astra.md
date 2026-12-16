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
