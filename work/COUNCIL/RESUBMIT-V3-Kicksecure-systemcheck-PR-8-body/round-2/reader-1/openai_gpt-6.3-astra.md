1. systemcheck has moved several privileged operations to privleap, but five passwordless sudo rules remain. This PR removes them because they grant broader access than systemcheck needs.

2. Where `user` can run sudo, they can bypass log-checker to read the full boot journal and run anondate as root with arbitrary arguments. Qubes-Whonix 18 blocks sudo for `user` by default, so its default configuration is unaffected.

3. It removes five unused `NOPASSWD` rules and leaves the remaining rules in place.

4. privleap already provides the access systemcheck needs and restricts anondate to fixed arguments. The remaining sudo rules either still have callers or grant no additional access beyond privleap.

5. I'd check that no supported configuration still needs the five rules, that the affected checks work through privleap, and that the excess access disappears on a system where `user` can run sudo. I'd also check whether package upgrades remove the old rules.

6. I'd skim the checklist boilerplate and disclosure:
   - “Legal agreements accepted.”
   - “By contributing to this organisation, you acknowledge you have read, understood, and agree to be bound by these these agreements:”
   - “The following items are optional but might be requested in certain cases.”
   - “Written with AI assistance: AI agents found the leftover rules, wrote the commit and this description, and ran the Qubes-Whonix and CI tests, with nothing re-run by hand.”

7. Yes. The default Qubes-Whonix configuration already blocks sudo, so I'd want to see whether the tests also covered a configuration where the removed rules actually granted access.
