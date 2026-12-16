# Council RESUBMIT-V3-gui-agent-linux-PR-280-prose, round 1 (prose, QubesOS/qubes-gui-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 34 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-gui-agent-linux-PR-280-prose/round-1/cut-body-r1.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Most pixmaps never leave the qube, for example glyphs, scratch pixmaps and client pixmaps." WITH "Most pixmaps never leave the qube."
- REPLACE "This change creates every other pixmap with plain `fbCreatePixmap()`, the same way empty pixmaps were already created." WITH "Use `fbCreatePixmap()` for all other pixmaps, as for empty ones."
- DELETE "Window pixmaps keep their grant pages, so the GUI daemon sees no difference."
- REPLACE "I measured a GTK3 window repainting 30 times per second. With this change, the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13." WITH "For a GTK3 window repainting 30 times per second, the qube's Xorg used about a third less CPU time on Fedora 44 and about half on Debian 13."
- REPLACE "The gain depends on how many temporary pixmaps an application creates, and I only measured this load." WITH "Savings depend on how many temporary pixmaps the application creates."
- REPLACE "I tested on bare-metal Qubes OS 4.3.2 in throwaway AppVMs on fedora-44-xfce and debian-13-xfce. I built packages from base 2ff799a and from this branch the way they ship, and alternated between the two builds." WITH "On bare-metal Qubes OS 4.3.2, I alternated packages built as shipped from 2ff799a and this branch in throwaway fedora-44-xfce and debian-13-xfce AppVMs."
- REPLACE "I counted the qube's Xorg CPU ticks over 20 s of the repaint, and both builds drew about 602 frames." WITH "I measured Xorg CPU ticks only for the GTK3 repaint; both builds drew about 602 frames in 20 s."
- DELETE "On Fedora, base took 63, 63 and 41 ticks and the branch took 38, 38 and 30. On Debian, base took 66 and 42 and the branch took 26."
- REPLACE "With both builds, an xterm, a GTK window, an RGBA window, a tray icon and an override-redirect popup all showed in dom0, and resize, hide and show worked." WITH "Both builds displayed an xterm, a GTK window, an RGBA window, a tray icon and an override-redirect popup in dom0; resize, hide and show worked."
- DELETE "  windows of e2e-rv3ga-fedora on dom0: RV3-ANIM RV3-ARGB RV3-POPUP RV3-TRAY RV3-XTERM"

### Reader

1. This reduces Xorg CPU use in Linux qubes by avoiding grant allocations for pixmaps the GUI domain never sees. GTK3 applications that repaint frequently can benefit substantially.

2. Users running applications that create many temporary pixmaps pay unnecessary CPU overhead because Xorg allocates, grants and revokes shared pages for every non-empty pixmap.

3. The driver keeps grant-backed storage for pixmaps marked `CREATE_PIXMAP_USAGE_BACKING_PIXMAP` and uses `fbCreatePixmap()` for everything else.

4. The GUI daemon only maps window pixmaps, and Composite already marks those with that usage flag. The driver can use the existing distinction without tracking pixmap lifetimes separately.

5. I’d check that every pixmap the GUI daemon can map carries that flag, including after window resizing and redirection changes. I’d also check that destruction handles both allocation paths correctly.

6. I’d skim the disclosure: “Written with AI assistance: an AI agent found the problem, Claude Opus 5.5 wrote the patch and this text and ran the tests on bare-metal Qubes OS 4.3.2, GPT 6.3 Astra reviewed the plan, patch and text, and none of it was checked by hand.”

7. Yes. I’d want to see how the CPU measurements were taken and whether the tests covered ordinary window display, resizing and repainting without rendering regressions.
