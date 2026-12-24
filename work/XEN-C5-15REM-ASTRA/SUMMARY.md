# Record coverage for the 15 remaining XL leads

Only one ID has explicit duplicate coverage: `XL-024/LAB.md:25` includes
`X44-0137-01` under `X44-0179-01`. Four other IDs have precheck records,
not completed lab verdicts. The remaining ten have no matching lab result
for the full lead.

| TSV status | IDs | What the records establish |
|---|---:|---|
| `covered-dup` | 1 | The sibling report explicitly covers both IDs. |
| `covered-in-LAB` | 4 | `PRECHECK-XL-019N` records three blocked checks and a partial observation for `V-017-03`. |
| `code-note-only` | 10 | Nine have an open `needs-lab` verdict. The two reviews of `X44-0147-04` disagree. |

These are evidence categories only. Do not import `code-note-only` as a
downgrade or `covered-in-LAB` as a successful test. The TSV notes preserve
the open verdicts. `PRECHECK-XL-019N/STATUS` reports three blocked checks,
zero reproduced and zero not reproduced.

Two proposed merges would overstate coverage. The tracker distinguishes
`X44-0147R-04` from `X44-0147-04` (matrix line 46). `X44-0147R-05` is the
ID that points back to the original. For `X44-0050-02`, the shared cause
with `X44-0034-01` does not establish that `XL-005` tested both cases.

## Scope

I checked the 15 IDs against 1 local and 71 archived `XV-*/VERIFY.md`
files, plus 53 archived and 21 local `XL-*/LAB.md` files. I also checked
the variant, precheck and tracker records cited in `REMAINING15.tsv`.
References start at `/srv/lanes/tracker-push/work/`, except `xenwave/`
references, which start at `/srv/lanes/`.

The read-only snapshot check identified Xen 4.19.6 in `r43` and 4.22.0 in
`r44` from `xen/Makefile`. I did not assess vulnerability reachability,
choose reproduction hardware or run new tests. `unassessed` does not
mean no hardware is needed. The full technical audit is incomplete.
