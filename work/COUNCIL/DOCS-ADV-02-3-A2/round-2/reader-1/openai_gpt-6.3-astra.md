1. This rewrites 20 advisories, reports 46 through 65, and reorganizes the index of 87 reports. It explains which findings affect a default Qubes installation, which require optional software, and what the tests actually demonstrated.

2. The old index says it covers 65 reports. Readers looking for problems that affect their own setup have to sort through a mixture of security bugs, reliability problems and hardening suggestions. Some reports also describe earlier claims that subsequent testing disproved.

3. The new index ranks findings separately for default installations and optional software, then lists every report by affected component. The individual reports lead with the impact, who is affected and what to do. They distinguish live results from calculations and test harnesses, give the upstream status and preserve corrections to earlier claims.

4. A finding can be serious for someone who installed an optional tool without meeting this repository's criteria for its first folder. Separating those cases helps readers decide whether to act. Keeping existing filenames also preserves links from upstream discussions.

5. I'd check three things before merging:

   - Report 49 says “These are not security vulnerabilities under the Qubes OS threat model as shown.” The next paragraph describes a demonstrated isolation break between Whonix workstations. The exception should be clear from the first statement.
   - The index says a compromised clock qube can stall calls until dom0 runs out of grant pages. Report 61 says exhaustion was calculated, not tested live. I'd keep that qualification in the index.
   - The index describes the other three Whonix profiles as fixed in report 49, but that report says the upstream pull request is still open. Can readers tell whether they need to apply a patch themselves?

6. I would have skipped these sentences because the surrounding text already makes the point:

   - “It is still worth fixing.”
   - “The other fixes are robustness and hardening.”
   - “They are still worth fixing: each is code that trusts input it shouldn't, in tools people use around Qubes.”
   - “The same ranking rule applies.”
   - “Other reports still have their latest patch.”

7. There is no section titled “Testing and verification.” I'd open “How it was shown” for findings where the distinction between a live result and a model changes what users should do. I'd leave the review records collapsed unless a claim or correction needed checking.
