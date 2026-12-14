# Family: docs

Documentation, website, news posts and the security pack.

These four repositories hold text, not code, and the code study did not cover them; their guides come from the repositories themselves (CI files, layout, recent history), the PR data and the documentation and security-writing studies. The writing rules for documentation are in [doc-style.md](../../../qubes-description-quality/references/doc-style.md), and those for security texts in [security-writing.md](../../../qubes-description-quality/references/security-writing.md).

| Repository | Test | Guide |
|---|---|---|
| qubes-doc | the Read the Docs PR build: `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html` | [repos/qubes-doc.md](../repos/qubes-doc.md) |
| qubes-posts | the shared `.website` job (built inside the website) | [repos/qubes-posts.md](../repos/qubes-posts.md) |
| qubes-secpack | none; `gpg --verify` each signed file | [repos/qubes-secpack.md](../repos/qubes-secpack.md) |
| qubesos.github.io | `make` (Jekyll); CI runs the `.website` job with html-proofer | [repos/qubesos.github.io.md](../repos/qubesos.github.io.md) |

## 1. What holds across the family

- The texts are short where they are PR bodies (non-empty medians of 4 to 14 visible words) and exact where they are user-facing (documentation pages, QSBs, announcements).
- Each repository has one owner of its form: the documentation style guide for qubes-doc, the QSB template for qubes-secpack, the fixed post forms for qubes-posts. A change follows that form instead of inventing one.
- Nothing is duplicated across them: documentation lives in qubes-doc, posts in qubes-posts (the website receives them through automated "autoupdate:" commits), signed security texts in qubes-secpack.
- Claims stay within the facts: "lets not oversell Qubes" ([qubes-doc#1609](https://github.com/QubesOS/qubes-doc/pull/1609)); QSBs never use severity adjectives.

## 2. Where the repositories differ

| | qubes-doc | qubesos.github.io | qubes-posts | qubes-secpack |
|---|---|---|---|---|
| Format | reStructuredText, Sphinx | Jekyll site | Markdown posts | plain text with signatures |
| CI | Read the Docs, fails on warnings | `.website` job, html-proofer | `.website` job | none |
| Commit subject median / p90 | 44 / 57 | 33 / 53 | 32 / 58 | 25 / 47 |
| Prefixed subjects | 12% | 11% | 34% (`Security:`, `Announcement:`) | 15% (`QSB-129:`) |
| PR bodies empty | 34% | 39% | 39% | 69% |
| Who merges | doc maintainers (unman, maiska) | the security team and the documentation lead | the documentation lead | the security team |

We don't write QSBs or project announcements; a security finding goes to the security team when it meets the claim bar, and the team writes the QSB.
