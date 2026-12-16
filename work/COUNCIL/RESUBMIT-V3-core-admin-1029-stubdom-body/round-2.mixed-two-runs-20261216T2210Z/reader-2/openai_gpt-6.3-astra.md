1. This changes how the stubdomain handles a virtual network interface that appears after boot. The title classifies it as a medium-priority security fix.

2. The title implies that a late-arriving vif isn't bridged. The consequences and who is affected are not stated.

3. It adds a vif that appears after boot to the bridge.

4. Not stated.

5. What causes the vif to appear late? What security boundary does the current behavior break? Does the fix also handle interfaces present at boot without disrupting existing networking?

6. None. I read the entire title.

7. Yes. I'd want to see the security impact reproduced and both interface arrival orders tested. The title alone doesn't establish either.
