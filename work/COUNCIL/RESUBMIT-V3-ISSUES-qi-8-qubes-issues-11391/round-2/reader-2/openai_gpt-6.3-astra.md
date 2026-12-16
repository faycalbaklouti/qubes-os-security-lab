1. The Qubes ISO builder can cache template RPMs that lack a valid Qubes signature. The report classifies this as a high-priority security issue.

2. People building Qubes ISOs can end up with unverified template RPMs in their cache. Whether those RPMs reach the resulting ISO is not stated.

3. Not stated.

4. Not stated.

5. Can an attacker supply such an RPM? Does the builder reuse it without checking its signature before including it in an ISO? What evidence supports the high priority?

6. None.

7. Yes. I’d want to see whether the builder merely caches the RPM or also trusts it during a subsequent build. No testing section is visible in the supplied text.
