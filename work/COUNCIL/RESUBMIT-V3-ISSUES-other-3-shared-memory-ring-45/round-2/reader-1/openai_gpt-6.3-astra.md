1. A peer can supply an invalid producer index that makes the firewall process more entries than the ring holds, eventually exhausting its memory. There's also a separate problem when an honest peer's counter wraps after 2^32 requests.

2. A malicious client qube or net qube can crash `qubes-mirage-firewall`, cutting off network access for every client behind it. With an honest peer, the backend can consume beyond the queued requests at wraparound. The effect on a live firewall in that case is not stated.

3. #46 rejects the invalid ring while keeping the other client connected. It also handles counter wraparound so each request is delivered once, in order. The implementation isn't stated.

4. The ring capacity bounds how many entries can legitimately be pending. Comparing the indices for equality alone doesn't enforce that bound. The text doesn't explain how #46 distinguishes valid wraparound from an invalid index.

5. I'd check that both request and response paths accept a full ring and handle legitimate wraparound. I'd also check how callers handle rejection and whether the wraparound test is included in the regression suite.

6. I skimmed the source references and the following sentences:
   - “Correction: the unit tests don't take `Ring.Rpc` across 2^32.”
   - “Written with AI assistance: AI models found this by code reading, ran the bare-metal and in-process tests, and wrote this text, and nobody re-ran the tests by hand.”

7. There's no “Testing and verification” section. I'd open “Firewall console and innocent client, main and #46” to check that the unaffected client retained connectivity after the firewall rejected the bad ring.
