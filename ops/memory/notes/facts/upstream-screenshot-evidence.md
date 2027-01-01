---
description: Read when choosing evidence for Qubes GUI pull requests and upstream issue reports.
provenance: "inferred, not a user decision"
---
GUI pull requests (2026-12-13): On qubes-desktop-linux-manager#366 and #362, maintainer marmarta said to test on an actual Qubes OS system before opening a PR and include a screenshot in the PR for GUI changes. She said this applies across repositories and that PRs missing the required evidence would be closed unread. For capture checks see [[notes/facts/lab-speed-and-shared-lab-recipes.md]].

Embedded images (2026-12-13, agent observations): The proof repo held Git LFS pointers, not PNG data (131 bytes in IF3, 130 in JQ-L5b). The public raw GitHub URLs served the PNGs. IF3 observed a redirect to media.githubusercontent.com. Check the final response, not the pointer size.

Issue reports: On 2026-12-24, the user said that upstream Qubes issues had “very useless screenshots,” after noting right-edge trimming. For these reports, treat real terminal captures as supporting artifacts, not default inline evidence: prefer decisive plain-text output and a proof permalink. Use a full-screen screenshot inline when the screen itself demonstrates a UI result or other behavior that text cannot show. Fix evidence selection before considering a new capture.