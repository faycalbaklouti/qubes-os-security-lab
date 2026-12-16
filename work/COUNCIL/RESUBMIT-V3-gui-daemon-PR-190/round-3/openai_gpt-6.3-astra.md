BLOCKING: none

NON-BLOCKING:
- The smallest fix is to raise the send buffer limit enough to accommodate one maximum-size image alongside the previous queue allowance. The diff does only that. | Keep both hunks in `gui-common/double-buffer.c:27,35`.
- `double_buffer_append()` owns queue growth. The sole definition at `gui-common/double-buffer.c:35` feeds the existing request check at line 55 and allocation check at lines 62–64. | Keep both checks. They enforce different bounds. No calculation, filter or scheduling logic is duplicated.
- I searched the supplied buffer implementation, vchan excerpt, decision record and repository guide for existing limits, queue helpers and fixtures. | Keep `MAX_CLIPBOARD_IMAGE_BUFFER_SIZE` from the protocol header. The existing `BUFFER_SIZE_MIN` accounts for 8,192 bytes of growth space, leaving 9,991,808 bytes for queued data alongside a maximum-size image when reallocating.
- No hunk, branch or test warrants deletion. The repository has no C unit-test harness. The reported live checks exercise image delivery and daemon termination rather than merely reaching a guard. | Keep the existing evidence. No tests change.
- The allocation ceiling rises from 10,000,000 to 77,108,864 bytes for all buffered traffic. The reported stopped-reader test confirms termination moves from paste 2 to paste 13. | Keep the explicit trade-off in the commit message. Comparison operators, clipboard defaults, protocol limits and existing tests remain unchanged.

CHOICE: n/a

VERDICT: ship
