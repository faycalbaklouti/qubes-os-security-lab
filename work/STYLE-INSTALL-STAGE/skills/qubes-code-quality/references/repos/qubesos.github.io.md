# qubesos.github.io

| | |
|---|---|
| Family | `docs` ([family guide](../families/docs.md)) |
| Languages | Markdown and HTML with Liquid (Jekyll), Ruby (`Gemfile`), JavaScript and CSS |
| Test | `make` (podman-compose with `jekyll serve`) or `make rootless`; CI runs the shared `.website` job (`_utils/gitlabci.sh`: a github-pages build plus html-proofer) |
| Lint | none separate; the CI build fails on broken links (html-proofer) |
| Reuse | the existing layouts and includes (`_layouts/`, `_includes/`), the data files in `_data/`, and the posts that arrive from qubes-posts (never edit `_posts/` by hand) |
| Fixtures | none: build the site and look at the changed page |

Read at `main` 43374c8 (14 Dec 2026). PR numbers: 147 merged PRs by maintainers and regular contributors out of the 200 most recently updated; commit numbers: 253 commits from those PRs.

## 1. What it is

The www.qubes-os.org website: news, the security center pages (QSB and XSA tables), downloads, the hardware compatibility list (`_hcl/`), mirrors and donation pages. A Jekyll site; the documentation itself lives in qubes-doc, and the posts in qubes-posts.

## 2. Code style

- Follow the website style guide linked from `CONTRIBUTING.md`, and the documentation style guide for anything that reads like documentation.
- Keep the front matter of each page as the layout expects; change shared markup in `_includes/` or `_layouts/` once rather than per page.
- `_posts/` and `attachment/` are refreshed by automated "autoupdate:" commits from the posts repository; change a post in qubes-posts.

## 3. Tests and CI

`.gitlab-ci.yml` includes `gitlab-website.yml` from qubes-continuous-integration. The `.website` job installs Jekyll, hunspell and pandoc, clones the site and runs `_utils/gitlabci.sh`, which builds with the github-pages gem and checks links with html-proofer; the built site is kept as `site.tar.gz` for a day. Locally, `make` serves the site on port 4000.

## 4. Packaging

None; the site is published from `master`.

## 5. Commits

- Subject: median 33 characters, p90 53; imperative and capitalized ("Add QSB-129", "Add XSAs released on 2026-12-11"); a prefix in 11%.
- Body in 45%. Most recent commits are the security team's QSB and XSA entries and automated post syncs.

## 6. PR descriptions

147 merged PRs: 39% empty; non-empty bodies have a median of 10 visible words (p75 28, p90 61). The title usually carries the whole change; a commit subject must stand on its own without a link ([#273](https://github.com/QubesOS/qubesos.github.io/pull/273)).

## 7. What reviewers ask for

- A change in the right repository: documentation in qubes-doc, posts in qubes-posts.
- A site that still builds and links that still resolve.

## 8. Avoid

- Editing synced content (`_posts/`, `attachment/`) by hand.
- Copying documentation text into a page instead of linking to doc.qubes-os.org.

## 9. Sources

- Code: QubesOS/qubesos.github.io `main` 43374c86df12072f2fab75826f0edfbedfd05cac (`.gitlab-ci.yml`, `Makefile`, `compose.yml`, `_utils/gitlabci.sh`, `CONTRIBUTING.md`); QubesOS/qubes-continuous-integration `gitlab-website.yml`.
- Thread quoted: https://github.com/QubesOS/qubesos.github.io/pull/273
