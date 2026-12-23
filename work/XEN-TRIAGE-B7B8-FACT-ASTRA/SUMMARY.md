# B7 and B8 factual check

done: 16/16 fact-checked (3 exact, 13 need corrections, 1 duplicate hits)

| Batch | Rows | Exact | Need corrections | Earlier batch duplicates | Own fact sheets |
|---|---:|---:|---:|---:|---:|
| B7 | 8 | 3 | 5 | 1 | 5 |
| B8 | 8 | 0 | 8 | 0 | 6 |

The duplicate is already recorded correctly: B7 `X43-0112-01` points to B4 `X44-0343-01`. It is one of the three exact rows. Four more r43 IDs belong in the alias lists for three existing records, not in the row count. The detailed report distinguishes those aliases from related B5 records and a parallel helper in another repository.

Both indexes have 11 columns and eight distinct IDs. The two batches agree with their summaries on route and priority totals. B7 has ten route entries for eight leads because two rows have two routes. It has six rows marked for both trees and two for r43 alone. All eight B8 rows list both trees. Four tracker-only rows have no sheet. The other 12 sheet references resolve in the tracker mirror, including B4.

The local release archives match the manifest commits for Xen 4.22.0 (`d45d5687f144`, Qubes `9b0525df4bcc`, 64 patches) and 4.19.6 (`54ee7c511ae7`, Qubes `60777e871b5a`, 84 patches). Historical checks used local Git objects and release tags. The largest corrections concern patch provenance, first release tags, branch-specific citations and memory units.

`FACT-CHECK.md` gives the line-by-line errata and evidence limits. `FACT-CHECK.tsv` preserves the input order. Checks were confined to local records and source citations. Some raw lab artifacts exist only as references in the mirror. No remote runs, exploit analysis, patches, posting or submission decisions were part of this check.
