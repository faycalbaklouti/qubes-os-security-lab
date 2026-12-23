# Batch 1 local evidence review

None of the ten rows establishes a new security impact. Three need live verification of the reported outcome, four are code notes, two repeat earlier records, and one draws an invalid conclusion from a property update.

| Verdict | Count | Original rows |
|---|---:|---|
| confirmed-source | 0 | none |
| needs-live-verification | 3 | 5, 10, 12 |
| code-note | 4 | 1, 6, 8, 11 |
| duplicate | 2 | 2, 9 |
| refuted | 1 | 3 |

The memory test checks target calculations, not actual allocations. The exit-status test never moves a file. The import and client tests do not show what happened to a real service. The USB tests show neither permanent access nor a host-wide outage. The GUI sanitizer reports point to the test double.

The two duplicates are the serializer ambiguity in `audit/phase1/core-admin.md` L5 and the UTF-8 conversion error in `audit/phase1/gui-daemon.md:130`. These are prior tracker records, not claims of upstream fixes. `qubes-app-linux-usb-proxy#66` also covers part of rows 1 and 11. Row 3 refutes the claimed equivalence between a derived tag update and a direct tag write, not every possible policy question.

`STATUS` counts local evidence reviews only. I reviewed the supplied scripts and logs, compared selected source functions and files across the pins, and searched the local history and tracker. I did not independently run the tests, validate new attack paths or assess a live system. There was no public submission.

`AUDIT.md` gives the per-row evidence. In `VERDICTS.tsv`, `yes` means the narrow component behavior is present in source, not that the release has a demonstrated security defect. `no` means the mechanism is absent, `partial` means mixed evidence within a group, and `not-established` means the claimed effect did not follow from the test. Grouped lead IDs are joined by `+`. Rows 4 and 7 were excluded.
