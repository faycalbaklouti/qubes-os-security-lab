# OPS-RENDER: Markdown render-and-look tool

The shared tool is ready on aws2. `/srv/lanes/tools/render_md.py` renders a Markdown file the way GitHub shows it on a repository page and takes five screenshots. Its `--check` mode lists the problems a reader would hit. It runs from its own venv `/srv/lanes/venv-render`, using a vendored github-markdown-css (light and dark), Noto Sans, Liberation Mono, Noto Color Emoji, octicons and Playwright's bundled Chromium. It needs no network except for remote images. Usage is in `/srv/lanes/tools/README.md`. Nothing was published.

## How to call it

```sh
# writes OUT/page.html, OUT/manifest.json, five PNGs, and OUT/tiles/ for long pages
/srv/lanes/tools/render_md.py FILE.md --repo-root CHECKOUT --out /srv/lanes/<LANE>/render
# one finding per line, exit 1 on any ERROR
/srv/lanes/tools/render_md.py FILE.md --repo-root CHECKOUT --check
/srv/lanes/tools/render_md.py --selftest
```

The screenshots are `desktop-light.png`, `desktop-dark.png`, `phone-light.png` and `phone-dark.png` (1280 and 390 px wide, `<details>` closed), plus `desktop-light-details-open.png`. Each one stops at 16000 px. Taller pages also get 4000 px tiles: by default only the light ones, or all of them with `--tiles all`. `manifest.json` lists the page heights, the tiles and the timings.

`--check` reports these as errors: broken relative links, links that leave the repository, missing anchors (in the same file or another `.md` file), links into the repository's own `main`/`master`/`HEAD` that point at a missing path, images without alt text, and tables wider than the desktop content width. It warns about headings that skip a level, code blocks without a language, table rows over 400 characters, and table cells with unbreakable text over 60 characters (sideways scroll on phones).

## What it reproduces

It uses markdown-it-py 4.3.0 with mdit-py-plugins 0.7.0 and linkify-it-py: GFM tables, task lists, strikethrough, footnotes in GitHub's markup, autolinks, alerts (`> [!NOTE]` and the rest, with octicons), and heading anchors with GitHub's slug and de-duplication rules. Raw HTML is filtered to GitHub's allow-list: `details`, `summary`, `sub`, `sup`, `kbd`, `br`, `img` and so on stay, while scripts, `style`, `class` and event handlers go. Code gets Pygments highlighting mapped to GitHub's `pl-*` classes. A bare `https://github.com/user-attachments/assets/<uuid>` line becomes a video box, as on GitHub. Links are underlined, as github.com shows them to logged-out readers. The content width is 838 px for a root `README.md` and 861 px for other files, as github.com uses at 1280 px.

## Test on three tracker documents

These are copies of the lab host's tracker checkout, with their relative targets, in `/srv/lanes/OPS-RENDER/tmp/tracker`. Each document was rendered on its own on aws2 (load average about 3.5).

| Document | Size | Render, wall time | Peak RSS | Page height (desktop / phone) | Check |
|---|---:|---:|---:|---|---|
| `README.md` | 132 KB | 12.0 s | 201 MB | 39361 / 60029 px | 3 errors, 14 warnings |
| `advisories/WORKAROUNDS.md` | 154 KB | 17.5 s | 203 MB | 52879 / 95357 px | 1 error, 6 warnings |
| `proofs/QubesOS__qubes-desktop-linux-manager__devices-widget-dispvm-templates-10754/README.md` | 13.6 KB | 3.5 s | 167 MB | 10421 / 11988 px | 0 errors, 6 warnings |

The self-test passes in 1.5 s. Each `--check` run takes under 1 s. An earlier run with all three renders in parallel took 252 s for the README, so lanes should render one document at a time.

The check errors in the tracker are real. They are not slug bugs in the tool: GitHub's own HTML for these pages has the ids that the tool computes.

- `README.md` line 28 and `WORKAROUNDS.md` line 14 link to `#24-...-devuan-6--30-sys-audio-policy-11-december-2026`. GitHub's id is `...-30-sys-audiopolicy-...`, because GitHub drops the `.` in `30-sys-audio.policy`.
- `README.md` line 34 links to `traces/README.md#post-fix-frontier-and-post-saturation-traces-2647`. That heading is now "Post-fix, frontier, post-saturation and upstream traces (26–56)".
- The table at `README.md` line 68 measures 1015 px in the 838 px content width, so it scrolls sideways. This was measured in our render, which uses GitHub's table CSS (`display: block; overflow: auto`), not on github.com itself.

These are for the documentation lane (DOCS-REFRESH) to fix; this lane changed no tracker file.

## Looked at against github.com

I compared side by side with Chromium captures of the live pages on github.com/faycalbaklouti/qubes-os-security-lab: desktop light (README and proof) and phone dark (WORKAROUNDS). Line breaks, fonts, heading sizes and rules, tables, inline code, blockquotes, images and dark colours match closely. Link underlines were missing and have been added.

What still differs:

- The page chrome. We draw only a plain file-name bar above the article: no repository header, file tree, line count, Raw/Copy buttons, outline button or footer. Screenshots of our page therefore start about 40 px lower than github.com's.
- Syntax highlighting comes from Pygments, not GitHub's highlighter, so colours on some tokens differ. Shell and text blocks look the same.
- Mermaid, GeoJSON/STL blocks and `$...$` math aren't rendered; they show as code or plain text. Emoji shortcodes such as `:smile:` stay as text; Unicode emoji render.
- Relative links point to local files, not `blob/main` URLs. Remote images load from the network, and a slow image host shows up as `slow_images` in the manifest.
- The video box is a plain `<video>` element pointing at the attachment URL. I didn't test whether it plays without a GitHub login, so treat it as a layout placeholder.
- Anchors are checked only on `.md` targets, so `#L10`-style line anchors aren't checked. github.com links into this repository are checked for the path only, not the anchor. Links into other branches or other repositories aren't checked.

## Model record

| Step | Model |
|---|---|
| Tool code, venv, vendoring, tests, visual comparison, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, 233 assistant messages; `ai-gateway-anthropic/claude-opus-5-5` fallback, 85) |
| Part of the work during a provider fallback | Claude Fable 5.2 (`anthropic/claude-fable-5-2`, 15 assistant messages) |

No subagents were started. Nothing was posted or published, and no proof folder is queued.
