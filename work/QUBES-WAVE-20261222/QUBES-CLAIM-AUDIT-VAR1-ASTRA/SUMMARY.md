# Variant audit

Three source behaviors remain after checking all eight reports. None establishes a new security impact.

| Verdict | Count | Reports |
|---|---:|---|
| confirmed-source | 3 | VAR-04, VAR-05, VAR-08 |
| needs-live-verification | 1 | VAR-03 |
| code-note | 0 | None as a whole report |
| duplicate | 4 | VAR-01, VAR-02, VAR-06, VAR-07 |
| refuted | 0 | Several subclaims were refuted, not entire reports |

VAR-04 has the highest priority, `[bug:mid]`. Preload cleanup can write incomplete volume settings on both branches. The r44 offline reload showed lost settings, not a physical disk change. A later full save can repair the file. Keep this with the earlier save-during-load work.

VAR-05 concerns stale relay metadata, not routing permission. VAR-08 measured r44 cache retention, not daemon exhaustion. Both are `[bug:low]`.

The Split GPG 2 service defaults to prompting and rejects a zero delay. Its test simulated completion and recorded a notification request. Neither Split GPG component has an r43 snapshot here.

Prior tracker records cover the UTF-8 rejection, XEmbed site, dotted relay setter and ordinary creation rollback. The relay reload crash does not follow from real event dispatch. The disposable creation case was not exercised. Keep the narrower observations with their existing records.

`AUDIT.md` gives source and log references. `VERDICTS.tsv` contains all eight grades. This was a local source and saved-evidence review, not a live run or a package inventory.
