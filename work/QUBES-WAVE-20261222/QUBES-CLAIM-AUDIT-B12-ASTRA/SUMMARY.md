# Batch 12 evidence review

done: 8/8 audited (4 confirmed-source, 2 needs-live, 1 code-note, 1 duplicate, 0 refuted)

The four source confirmations cover the pool save retry, GUI default reset, policy socket replies and partial registration write. They apply only to the local behavior described in [AUDIT.md](AUDIT.md).

The clipboard fixture reads a buffer directly. The LVM fixture records a removal request without executing it. Neither demonstrates the reported end result. The agent fixture uses ports outside the allocator's range, so it supports only a code note.

The mapcache row repeats two previously documented defects. Its comparison adds evidence for r44, not an r43 control. The absence of patch 0003 on r43 does not establish that the underlying behavior is absent.

Of 83 nonblank excerpt lines, 81 match exactly. Rows 9 and 10 abbreviate temporary paths. Rows 3 and 5 omit compiler warnings. The two pairs of lead IDs remain grouped in [VERDICTS.tsv](VERDICTS.tsv). Release flags refer to local observations only. No harness was rerun and no live impact was assessed.
