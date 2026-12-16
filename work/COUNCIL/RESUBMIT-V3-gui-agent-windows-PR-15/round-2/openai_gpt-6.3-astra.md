BLOCKING: none

NON-BLOCKING:
- The smallest fix is to use the new capture’s dimensions for the screen window, grant count and dump header. The diff does that plus [omeg’s requested changes](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15#pullrequestreview-6284104768). | Keep all three changes.
- `GetDuplication()` establishes the capture dimensions. `StartFrameProcessing()` publishes them at `gui-agent/main.c:1144-1147`. `SendWindowCreate()` consumes them at `gui-agent/send.c:118-119`, and `SendScreenGrants()` at `gui-agent/send.c:76-77`. `SetVideoMode()` retains registry writes at `gui-agent/resolution.c:181-182`. | Keep the capture path as the sole writer of active dimensions.
- `ShareFramebuffer()` at `gui-agent/capture.c:359` and `StartFrameProcessing()` at `gui-agent/main.c:1158` both calculate the page count. I searched the supplied patch, base excerpts and repository guide for `FRAMEBUFFER_PAGE_COUNT`, `ALIGN`, `NUM_PAGES`, `page_count` and `MAX_GRANT_REFS_COUNT`. | Keep both `NUM_PAGES` calls. There were two calculations before, and the capture context exposes no stored count.
- No removable branch or test. The repository provides manual diagnostics (`dump-windows`, `test-window`, `pattern-generator`), and the patch changes no tests or guards. | Nothing to delete. This was a source review, not a Windows build or live resize test.
- The existing seamless-mode comparison at `gui-agent/main.c:732` now detects an in-guest resize and requests the host resolution again. Page-size arithmetic now starts with `size_t`. No comparison operators, defaults, grant limits or wire formats change. | Keep both effects.

CHOICE: n/a

VERDICT: ship
