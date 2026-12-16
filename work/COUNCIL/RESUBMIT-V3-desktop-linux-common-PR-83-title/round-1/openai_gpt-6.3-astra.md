BLOCKING: none

NON-BLOCKING:
- T7: “changing more text would need a new prose round on the body” overstates D2.9, which requires regeneration after code or rule changes. | Replace with “The existing title describes the change without claiming a speed-up.”
- The plan checks the body for an old tag but omits the final title check. | Run D6 against the unchanged `body.md` with the new title. Confirm `title.txt`, `title_suffix`, `title_file` and `push.md` agree. Keep the decision records internal and leave the code, commits, bundle, body, folds and links unchanged.

CHOICE: A. Keep `appmenus: skip menu updates for auto-cleanup disposables [perf:low]`. The lowercase imperative follows the repository guide §5 and [Marek’s title guidance](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205). B adds “redundant” without clarifying which updates are skipped. C gives too much weight to how often the calls occur. The measured reduction from two calls to zero supports `perf`, but neither the timings nor a user report supports `mid`. The separate GUI qube remains unmeasured. [Marek’s prioritization guidance](https://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) favors reported problems. A priority change alone requires no body rewrite under D4.9.

VERDICT: ready after the non-blocking changes
