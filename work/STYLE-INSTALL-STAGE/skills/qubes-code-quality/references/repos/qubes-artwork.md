# qubes-artwork

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | none; build with the Makefiles and check the images by eye on Qubes OS |
| Lint | none in CI |
| Reuse | the build helpers in `bin/` |
| Fixtures | none |

Read at `d916574d8468` (main, 2026-11-10). PR data: 55 PRs (2016-03 to 2026-11). Commits: 15 since 2024-12-14 (8 human non-version), so the guide also uses 5 years of history (38 human non-version commits).

## 1. What it is

The Qubes branding and image assets: logos, qube-type icons in every size (`icons/`), wallpapers (`backgrounds/`), the Plymouth boot theme (`plymouth/`), installer and first-boot themes (`anaconda/`, `firstboot/`), and EFI boot graphics (`bootloader/`). Mostly SVG (77) and PNG (67) files plus per-directory Makefiles; it ships in dom0 and in qubes.

## 2. Code style

- Images: `HACKING` says "Before commit, run images through qvm-convert-img", i.e. convert any raster image through a disposable before adding it.
- Icons are drawn as SVG under `icons/scalable/`; PNG sizes are rendered at build time by `icons/Makefile.common` (spec `BuildRequires: inkscape`, `GraphicsMagick`, `python3-qubesimgconverter`). Don't commit pre-rendered PNGs for SVG-sourced icons: [#53](https://github.com/QubesOS/qubes-artwork/pull/53) deleted 213 of them.
- Adding an icon set touches four places, as `11e3346` ("Add icons for remote vms") shows: the SVGs, the `ALL` list in `icons/Makefile.common`, `%files` in `qubes-artwork.spec.in`, and `debian/install`.
- Icons used by only one application live with that application ("I'd still prefer to keep icons with the application they are for", [#39](https://github.com/QubesOS/qubes-artwork/pull/39)).
- Scripts in `bin/` (`mkkdewallpaper.sh`, `mkpadlock.py`) are build helpers; Plymouth logic is plain theme script (`plymouth/qubes-dark/`).

## 3. Tests and CI

No unit tests or linters. CI (`.gitlab-ci.yml`) includes the `r4.3` base, host and VM templates: it builds the RPM and Debian packages and installs them. Visual results are checked by people and openQA: marmarta exported an SVG at several sizes in several programs and found "a dark line between shapes" ([#46](https://github.com/QubesOS/qubes-artwork/pull/46)); marmarek checks the boot splash in openQA screenshots ([#41](https://github.com/QubesOS/qubes-artwork/pull/41), [#47](https://github.com/QubesOS/qubes-artwork/pull/47)). For a visible change, attach before/after renders at the sizes the icon ships in, and for Plymouth a photo or screenshot of a real boot on one and on several screens ([#44](https://github.com/QubesOS/qubes-artwork/pull/44)).

Local build: the Makefiles (`make all`, `make install DESTDIR=...`) need the tools above; the shipped packages are built by qubes-builderv2.

## 4. Packaging

- `qubes-artwork.spec.in` (about 1000 `%files` lines) and `debian/install` (1017 lines) name every installed file; both change with the assets ("debian packaging needs update", [#50](https://github.com/QubesOS/qubes-artwork/pull/50)). Debian registers the default wallpaper through alternatives (`debian/alternatives`, [#51](https://github.com/QubesOS/qubes-artwork/pull/51)).
- New formats required by a distribution are added beside the old ones (JPEG XL wallpaper for Fedora 42, [#49](https://github.com/QubesOS/qubes-artwork/pull/49)).
- `version` (4.3.9) and `rel` change only in marmarek's `version X` commits (40 of 43 commits that ever touched them). PRs don't bump.

## 5. Commits

| Measure | Since 2024-12-14 (8) | 5 years (38) |
|---|---|---|
| Subject median / p90 | 42 / 55 chars | 33 / 59 chars |
| `component: summary` | 1 of 8 (`rpm:`) | 26% (`plymouth:` 6, `rpm:`, `backgrounds:`, `ci:`) |
| Body present | 5 of 8, median 3 lines | 55% |
| Issue references | 2 (bare `QubesOS/qubes-issues#N`) | 9 |

Subjects are capitalized sentences, mostly imperative ("Set default desktop background on Debian too", "Include default background in jxl format too"); a few designers' commits use past tense ("Improved icons"). Merges: marmarek's signed merge commits (45 of 45 merged PRs).

## 6. PR descriptions

44 merged human PRs: median 5 visible words, p75 14, p90 48; 27% are empty, 20% reference an issue, 7% show an image, none use headings or `<details>`.

- [#51](https://github.com/QubesOS/qubes-artwork/pull/51) (marmarek, 15 words): why Debian needs it, then the issue line.
- [#44](https://github.com/QubesOS/qubes-artwork/pull/44) (marmarek, 55 words): the multi-screen cause and the upstream Plymouth issue.
- [#46](https://github.com/QubesOS/qubes-artwork/pull/46) (contributor, 57 words): what changed in the SVG structure and that it is "unlikely to affect visual representations".

Closed without merge (8 human PRs): duplicates ([#27](https://github.com/QubesOS/qubes-artwork/pull/27)/[#28](https://github.com/QubesOS/qubes-artwork/pull/28)), a fix whose cause was elsewhere ([#41](https://github.com/QubesOS/qubes-artwork/pull/41) replaced by [#44](https://github.com/QubesOS/qubes-artwork/pull/44)), moving app icons here ([#39](https://github.com/QubesOS/qubes-artwork/pull/39)), unsolicited platform art ([#6](https://github.com/QubesOS/qubes-artwork/pull/6)).

## 7. What reviewers ask for

marmarek (30 comments) and marmarta (7); ninavizz for design.
- **Pixel-level checks at real sizes**: "There looks to be a 1px gap in bottom part" ([#46](https://github.com/QubesOS/qubes-artwork/pull/46)).
- **One commit, signed**: "could you squash the commits into one commit?" and "signature is missing" ([#46](https://github.com/QubesOS/qubes-artwork/pull/46)).
- **Packaging kept complete**: [#50](https://github.com/QubesOS/qubes-artwork/pull/50).
- **Fix the real cause**: [#41](https://github.com/QubesOS/qubes-artwork/pull/41) to [#44](https://github.com/QubesOS/qubes-artwork/pull/44); unrelated removals get questioned ([#47](https://github.com/QubesOS/qubes-artwork/pull/47)).

## 8. Avoid

- Raster images that didn't go through `qvm-convert-img`; pre-rendered PNGs for SVG icons.
- New files without spec and `debian/install` entries.
- Moving application-specific icons into this repository.
- Restyling existing art or logos without a design discussion first.

## 9. Sources

Commit `d916574d8468`; `HACKING`, `README.md`, `.gitlab-ci.yml`, `Makefile`, `icons/Makefile`, `icons/Makefile.common`, `qubes-artwork.spec.in`, `debian/install`, commits `11e3346`, `ba91fe9`. Data: the GitHub PR export the PR export (2026-12-14) (55 PRs), `data/commit_norms_human.json`, `data/commit_norms_5y_quiet_repos.json`, `data/pr_stats.json`, `data/review_stats.json`.
