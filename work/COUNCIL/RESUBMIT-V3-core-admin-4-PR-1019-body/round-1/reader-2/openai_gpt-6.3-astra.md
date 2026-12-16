1. This fixes how `firewall.Set` and `notes.Set` handle requests with no payload. Both methods will accept empty input.

2. The two methods currently reject empty payloads. Who encounters this and what operation fails are not stated.

3. It allows an empty payload in both methods.

4. Not stated.

5. What should an empty payload do in each method? I'd check the resulting firewall policy and notes, and verify that malformed nonempty payloads are still rejected.

6. None. I read the entire title.

7. Yes. I'd want to see the resulting firewall rules and notes after an empty request, rather than just a successful return.
