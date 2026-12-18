1. **What is this about?**

This rewrites the Qubes OS security advisories and community VPN guide audits so readers can see what went wrong, whether they're affected and what to do about it. It also explains which findings have official fixes and which claims the tests actually support.

2. **What goes wrong today, and for whom?**

Qubes users can lose protections they rely on, including firewall restrictions, microphone isolation and window identification. Users who set up VPN qubes from community guides can also send traffic outside the tunnel without realizing it. Some of these problems already have official fixes.

3. **What does the change do?**

It reorganizes 14 Markdown files, puts practical advice near the top, updates fix availability and distinguishes live observations from assisted tests, models and source analysis. It changes documentation, not Qubes itself.

4. **Why this approach?**

Readers need to know whether to install an update, apply a workaround or check their configuration before reading the technical analysis. Separating demonstrated effects from possible consequences also makes the severity claims easier to judge.

5. **What would you check or ask before merging?**

- The QSB-132 advisory recommends 4.3.21, but its “Am I affected?” example still says no released version has a fix as of 8 December. Can that example reflect the current recommendation?
- Do the package versions, repository availability and restart instructions agree with the linked bulletins?
- Do the indexes and individual reports agree about which results required lab assistance?
- Do the relative links, tables and collapsed sections render correctly on GitHub?

6. **Which sentences would you skim or skip?**

I would skip these on repeated appearances or when looking for the affected versions and workaround:

> This page is not an official Qubes Security Bulletin, and neither is any other advisory in this repository.

> The attacker controls only the qube.

> The firewall is enforced outside the qube, in its net qube (`sys-firewall` by default), with rules that you set in dom0.

> This audit used third-party AI services.

> Material shared with them and published here cannot be treated as confidential.

> Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier.

> The ledger does not record which model did which step.

> The agents of this audit never post on the forum ([upstream status][upstream]).

7. **Would you open “Testing and verification”? Why or why not?**

There is no section with that title in the supplied text. I would open the evidence sections for the claims that depend on lab assistance or distinguish a proposed patch from an official fix. I would leave the detailed source walkthroughs collapsed unless I needed to resolve a discrepancy.
