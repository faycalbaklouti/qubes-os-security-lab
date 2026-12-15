BLOCKING: none

NON-BLOCKING:
- Opening and impact (W7, S4, T3): “the rules of that qube. The next qube can be the same one coming back with stricter rules, or another qube that got the address.” The repeated noun and shift to past tense obscure the distinction between restarting and reusing an address. [#905](https://github.com/QubesOS/qubes-core-admin/pull/905) objects to repetition. | “The next qube to use that address inherits the old rules until qubes-firewall loads the new ones. This can be the same qube returning with stricter rules or a different qube.”
- Subject and order: the unprefixed imperative and the revised opening stand on their own. The problem precedes the implementation, as in [#883](https://github.com/QubesOS/qubes-core-admin/pull/883) and [#910](https://github.com/QubesOS/qubes-core-admin/pull/910). | Keep both.
- Timing and scope: the proof supports “can stay in place for seconds” with delayed DNS responses, including lookups for another qube. The final paragraph distinguishes publishing a rule from enforcing it. The documented remaining race warrants the extra sentence (T7; [#908](https://github.com/QubesOS/qubes-core-admin/pull/908)). | Keep the qualification and limitation. Leave the measurements in the proof.
- Compatibility: `qubes/firewall.py:456-458,562-579` confirms that an empty list produces the drop policy. `qubesagent/firewall.py:122-123,313-318` confirms that a missing policy produces a parse error and fallback blocking. This explains why the patch writes a policy instead of deleting everything, the sort of rationale requested in [#876](https://github.com/QubesOS/qubes-core-admin/pull/876). | Keep the explanation. Don't imply that deletion would allow traffic.
- Shared addresses and failed writes: both exceptions match the diff and its tests. Preserving another running qube's rules and allowing shutdown to proceed explain decisions the subject alone cannot convey ([#876](https://github.com/QubesOS/qubes-core-admin/pull/876)). | Keep both. Leave deferred changes, address-family handling and test mechanics to the diff.
- Reference and omissions: the bare issue reference belongs last because the change leaves a race. The repository guide, section 5, and [#825](https://github.com/QubesOS/qubes-core-admin/pull/825) support the qualified reference. D2.8 assigns verification and disclosure to the PR. | Keep the reference without `Fixes`. Omit folds, proof links, model trailers and priority tags from the commit.
- Mechanical check: `style_check.py --kind commit-msg` reported zero failures and warnings, but skipped its linguistic detectors because spaCy was unavailable. | Treat the D0 assessment as manual.

CHOICE: n/a

VERDICT: ready after the non-blocking changes
