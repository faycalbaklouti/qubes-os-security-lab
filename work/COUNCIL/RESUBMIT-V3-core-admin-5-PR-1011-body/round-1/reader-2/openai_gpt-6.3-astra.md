1. This PR prevents a qube from starting if its NetVM already has that IP address in use. The check is scoped to the qube’s NetVM.

2. Users can start a qube with an IP address already in use on the same NetVM. The consequences are not stated.

3. It refuses to start the qube when its IP address conflicts with one already in use on its NetVM.

4. Not stated.

5. How does it determine whether an IP is in use? Does it handle simultaneous starts, allow the same IP on different NetVMs, and tell the user which qube has the conflicting address?

6. None.

7. Yes. I’d want to see a conflicting start rejected and a valid start succeed. No testing section is visible in the supplied text.
