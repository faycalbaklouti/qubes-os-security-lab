# render_md.py: see Markdown the way GitHub shows it

`render_md.py` renders a Markdown file like GitHub's repository page, takes screenshots of it, and checks it for problems a reader would hit. It runs on aws2 from its own venv, `/srv/lanes/venv-render`, with a vendored stylesheet, fonts and Chromium, and needs no network except for remote images.

```sh
# Render: writes OUT/page.html, OUT/manifest.json and five screenshots
/srv/lanes/tools/render_md.py proofs/x/README.md --repo-root /path/to/checkout --out /srv/lanes/<LANE>/render

# Check: one finding per line, exit 1 if there is any ERROR
/srv/lanes/tools/render_md.py proofs/x/README.md --repo-root /path/to/checkout --check

# Self-test of the tool itself
/srv/lanes/tools/render_md.py --selftest
```

The screenshots are `desktop-light.png`, `desktop-dark.png`, `phone-light.png` and `phone-dark.png` (1280 and 390 px wide, `<details>` closed as a reader first sees them), plus `desktop-light-details-open.png` with every `<details>` opened. Screenshots stop at 16000 px. A taller page also gets 4000 px tiles in `OUT/tiles/` (`--tiles light` by default, `all` or `none`), and `manifest.json` lists the page heights and tiles. Look at the PNGs before you ship a document; the check does not judge layout.

`--check` reports these:

| Level | Finding |
|---|---|
| ERROR | broken relative link, link that leaves the repository root, missing `#anchor` (in this file or another `.md` file) |
| ERROR | link into this repository's `main`/`master`/`HEAD` that points at a missing path (repository taken from `--repo-url` or the git remote) |
| ERROR | image without alt text (Markdown or `<img>`) |
| ERROR | table wider than the desktop view (it scrolls sideways) |
| WARN | heading that skips a level, code block without a language, table row over 400 characters, unbreakable table cell text over 60 characters |

`--repo-root` defaults to the file's git top level (or its directory). Relative links resolve as GitHub does: from the file's directory, or from the repository root when they start with `/`. Raw HTML is filtered like GitHub's allow-list (`<details>`, `<summary>`, `<sub>`, `<sup>`, `<kbd>`, `<br>`, `<img>` and the rest stay; `style`, `class`, scripts and event handlers go). The page uses 838 px of content width for a repository's root `README.md` and 861 px for other files, as github.com does at 1280 px (`--layout` overrides this).

Known differences from github.com are listed in the OPS-RENDER lane summary on the lab host (`/srv/qubes-lab/runs/completion-20261212/OPS-RENDER/SUMMARY.md`).
