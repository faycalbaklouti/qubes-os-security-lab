# Sweep 3: local claim audit

Three of six primary claims were already documented. The other three are a confirmed keyboard notification difference, an unverified menu outcome and a block lookup code note.

| Verdict | Count | Records |
|---|---:|---|
| confirmed-source | 1 | VAR-20 |
| needs-live-verification | 1 | VAR-19 |
| code-note | 1 | VAR-24 |
| duplicate | 3 | VAR-21, VAR-22, VAR-23 |
| refuted | 0 | None |

The tracker records the `ip6` typo, the core-admin #918 discussion of `maxmem` resets and the desktop-linux-common #81 clone-menu test. These matches cover the main claims, not every secondary point. The `provides_network` observation in VAR-21 remains distinct.

Only VAR-22's runtime handler pair is r44-only. For VAR-19, both trees have the GuiVM set handler, but only r44 has the template set handler. VAR-24's fake database supplied the error; it did not demonstrate the reported database exception.

`AUDIT.md` gives the corrected line references, evidence limits and prior records. `VERDICTS.tsv` gives one decision per input. This was a local source and records comparison, not a live test or a security assessment.
