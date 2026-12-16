1. A Split GPG client can change which keys the backend trusts. That decision affects every client sharing the backend.

2. One client can make the backend trust an arbitrary key already in its keyring, affecting other clients that rely on the same backend.

3. Not stated.

4. Not stated.

5. What permissions does the client need? Does the trust change persist, and how does it affect operations performed by another client? What prevents it after the fix?

6. None.

7. Yes. I'd want to see one client change the trust setting and a second client observe the effect, before and after the fix. No testing section is visible here.
