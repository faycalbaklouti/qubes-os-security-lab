# Functional review proof page

Repeated refreshes can remove menu entries. The directory helpers also raise an exception with the qube objects used by the integration tests. Put those two blockers first, followed by the twelve other findings.

Options:

1. Put each finding in its own section. Exact paths fit, but the 14 results are harder to scan together.
2. Use a narrow finding/outcome table, blockers first. Link each row to the exact source location, keeping long paths out of the table cells. Put selected, scrubbed output under named folds and state where tests used fixtures or fault injection.
3. Put the full reports and raw logs in the tracker. This would repeat the review and could publish unrelated material; use only relevant functional evidence.

Choose option 2 with two tables, one for blockers and one for follow-ups. Put a plain-English finding name and its evidence tier in each row. Point to exact lines on the reviewed commits and link all three pull requests at the top. Follow [the contribution instructions](https://doc.qubes-os.org/en/latest/introduction/contributing.html) by naming the models in the review and council records. Do not claim human verification or link to a maintainer request that cannot be located.

Include only the requested scope sentence about the separate security review. State which checks used offline fixtures, a source comparison, API-call counts, or an icon-only RPM transaction. The verification section will give the Python and RPM context, exact available suite commands, pass counts, staged file permissions, and selected functional output. Do not present the excerpted logs as complete runs or as a test of a fix.

This is a new tracker README, not a PR body or a GitHub issue. Render at phone and desktop widths in both themes. Run the renderer checks and the issue-mode style checker for `faycalbaklouti/qubes-os-security-lab`. Review the exact patch for the handoff. No upstream code, posts, or direct publication.
