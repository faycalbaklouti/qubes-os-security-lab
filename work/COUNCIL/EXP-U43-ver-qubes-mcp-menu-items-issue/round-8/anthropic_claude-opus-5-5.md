BLOCKING: none

NON-BLOCKING:
- Issue paragraph 3, "There it runs as the dom0 user": "There" can point back to "the GUI domain of the qube" as well as to "dom0". With a separate GUI domain, the refresh runs as that qube's user, not the dom0 user. That makes this a T7 scope slip, though not a false claim on the default setup that was tested. The cited lines 59-74 and `qubes.UpdateAppMenusFor` lines 8-15 at `3667bff` confirm the fact. | Replace with: "In dom0 it runs as the dom0 user ([`qubes.UpdateAppMenusFor`](…)), so it can recolour only PNGs that the dom0 user can write."
- Facts I checked against the sources, with no change needed:
  - `services.py` L45-48 is quoted correctly, and `svc_set_feature` checks only the type and length (L596-610).
  - The `domain-feature-set:menu-items` handler at L202-209 starts the refresh, and `template_for_file` returns only a file that exists.
  - In `appicons_create`, source and destination resolve to the same file for both payloads.
  - The `default-menu-items` copy is at L604-612. It copies from the template, or from the source qube on a clone, so "from the template" is correct as far as it goes.
  - The prototype `8fa3f8a` refuses the whole value when an entry has `..`, puts `firefox.desktop` into three tests, and uses the stated regex.
  - QubesOS/qubes-desktop-linux-common#84 only filters out entries that are empty or contain `/`, keeps `org..example`, and still showed "Open" today.
  - Upstream `main` is still `9bf3b7d` (`git ls-remote`).
  - Nothing to change.
- The `[sec:low]` tag differs from the `[bug:low]` tag on QubesOS/qubes-desktop-linux-common#84. This is consistent: on stock Qubes, setting the feature needs Admin API permission, so there is no boundary crossing there. qubes-mcp gives that permission to the hub and to leads and states that the keys change "nothing outside the qube itself". So these are two threat models in two projects, not one issue and its fix PR. | No change. If a maintainer asks, explain it in one sentence.
- The hub call is described twice in the visible text: in paragraph 1 and again at the end of paragraph 2. The repetition is mild (T2/T3) and was declined in round 7 with a reason that still holds. | Optional: shorten the last sentence of paragraph 2 to "The hub's call used the absolute path `/home/user/picture.desktop` (first fold)."
- The remaining decisions are ones the maintainers would accept:
  - The attacker and the effect come first, then the project's own rule is quoted with a permalink, then one call with up to 6 output lines, then the cause, the option and one direct question (ISSUES.md rules 7 and 9, SECURITY-WRITING.md s. 2).
  - One fold per run, with the full proof behind the link.
  - No diff, because the prototype is a direction and the PR would be written again.
  - `default-menu-items` is hedged with "should", which fits W4 and T7.
  - The disclosure line and the trailer are present.
  - `TRACKER_SHA` is filled by the judge, as POSTING.md item 1 says.
  - The checker's S6 warning hits only the required `Models used:` line.
  - The extra length (598 visible words against a median of 144) is the price of the claim bar for a `sec` item, and the evidence sits in folds. Maintainers would accept that trade-off over a shorter text without proof.

CHOICE: Validate both menu features in `svc_set_feature`, not drop them from `FEATURE_KEYS`. Dropping them takes away menu customisation that the design gives the hub on purpose. A check keeps that feature and follows the repository's own pattern: keys and suffixes are already checked with a regex allowlist (`_FEATURE_SUFFIX_RE`, `services.py` L50). It also works on every Qubes release whether or not QubesOS/qubes-desktop-linux-common#84 is merged. The issue already leads with this option and asks the question directly, which is right.

VERDICT: ready after the non-blocking changes
