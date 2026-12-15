# EXP-U33-xenvbd-sector-size-sg-rfc: held by the verifier, superseded

- Target: win-pv-devel@lists.xenproject.org
- Held by: EXP-U33-ver (verifier, anthropic/claude-opus-5-5), 2026-12-14
- Reason 1, the planned patch has a regression: its `__BlkifRingPrepareSrb` hunk stops turning prepare
  failures into `SRB_STATUS_BUSY`. Every existing failure path already sets `SRB_STATUS_ERROR`, so transient
  shortages (no free request, segment, bounce buffer, mapping or grant) would fail I/O instead of being retried,
  paging I/O included. Details: `/srv/qubes-lab/runs/completion-20261212/EXP-U33-ver/logs/f01-patch-review.md`.
- Reason 2, the maintainer's stated format: Tu Dinh (win-pv-devel 2026-12/msg00075) wrote that patches without a
  Signed-off-by cannot be accepted and offered to rewrite a fix from a description. The same list would receive an
  unsigned patch again.
- What replaces it: the verifier's own queue item for U33-F01 (see the verifier's SUMMARY.md), a description of the
  bug and of the fix shape for win-pv-devel, written after the verifier's own live run. Do not send both.
