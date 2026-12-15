No new issue: the bug is already open as QubesOS/qubes-issues#11352 (opened by emanruse,
labels `needs diagnosis`, `C: networking`, `affects-4.3`). Our diagnosis comment from 2026-12-10
(https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7572883790) already explains the
mechanism and the two possible outcomes (fix the code, or reword the docs). No maintainer has
replied yet.

Do not post another comment. The PR (`pr.md`, `Fixes QubesOS/qubes-issues#11352`) shows up in the
issue's timeline by itself, and a second comment from us three days after the first, with no
maintainer reply in between, would only add noise.

If a maintainer later answers that deleting the tables on stop is intended, close the PR without
argument and offer a one-line doc change instead ("If the service crashes ..." instead of "is
stopped").
