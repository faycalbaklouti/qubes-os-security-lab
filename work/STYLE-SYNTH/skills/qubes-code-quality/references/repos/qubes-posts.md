# qubes-posts

| | |
|---|---|
| Family | `docs` ([family guide](../families/docs.md)) |
| Languages | Markdown with Jekyll front matter |
| Test | the shared `.website` job (the post is built inside the website); locally, copy the post into a qubesos.github.io checkout and run `make` there |
| Lint | none separate; the website build checks links |
| Reuse | the fixed forms of earlier posts: "QSB-NNN: <title>" announcements that reproduce the signed QSB, and "XSAs released on <date>" posts with their verdict line |
| Fixtures | none |

Read at `main` 2d34800 (14 Dec 2026). PR numbers: 120 merged PRs by maintainers and regular contributors out of the 168 collected; commit numbers: 279 commits from those PRs.

## 1. What it is

The news posts of www.qubes-os.org, one file per post named `YYYY-MM-DD-slug.md` with `layout`, `title` and `categories` in the front matter. Posts reach the website through automated "autoupdate: _posts" commits.

## 2. Code style

- Security posts follow fixed forms. An XSA post opens with one verdict line, "The security of Qubes OS is **not** affected." or "**is affected**", then one line per XSA with its QSB or the reason it doesn't matter for Qubes. A QSB post links the signed QSB at a commit and reproduces it ([2026-12-11 post](https://github.com/QubesOS/qubes-posts/blob/2d3480035b16416a179ee4d9ccb2e05dad64bb84/2026-12-11-qsb-129.md)).
- Put what users must do or know first ("The user facing material should be at the head", [#146](https://github.com/QubesOS/qubes-posts/pull/146)).

## 3. Tests and CI

`.gitlab-ci.yml` runs the shared `.website` job (`build:posts`), which builds the website with the posts and checks links.

## 4. Packaging

None.

## 5. Commits

- Subject: median 32 characters, p90 58. A prefix in 34%, in the forms the posts use: `Security: QSB-129`, `Security: XSAs released on 2026-12-11`, `Announcement: ...`, `Release: ...`.
- Body in 18%. Almost every recent commit is by the project's documentation lead.

## 6. PR descriptions

120 merged PRs: 39% empty; non-empty bodies have a median of 4 visible words (p75 9, p90 26).

## 7. What reviewers ask for

- Claims no stronger than the facts ("I think the original statement is too strong", [#146](https://github.com/QubesOS/qubes-posts/pull/146)).
- The user-facing part first, with dates and versions checked.

## 8. Avoid

- Severity adjectives or claims beyond the QSB text in a security post.
- Editing a published post's meaning without a note; fix typos and links in their own small commits.

## 9. Sources

- Code: QubesOS/qubes-posts `main` 2d3480035b16416a179ee4d9ccb2e05dad64bb84 (`.gitlab-ci.yml`, recent posts).
- Thread quoted: https://github.com/QubesOS/qubes-posts/pull/146
