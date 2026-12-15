# QubesOS/qubes-desktop-linux-common#83 (perf(appmenus): skip menu updates for auto-cleanup disposables) - clarity judgement

Live state read 2026-12-12: head 9428ee944545, open, codecov bot only, nothing quoted.

What a maintainer needs first: qvm-appmenus does nothing for auto-cleanup disposables, but the extension still calls
it (and the create path awaits it). The opening and the side-effect paragraph say that; left as is.

Problems in the live body:
- "Unit tests", "Test with core-admin's DispVM code" and "Live check" were consecutive lines with no blank line, so
  GitHub rendered them as one paragraph mixing three different evidence tiers. Now separate paragraphs. Same for the
  4.3 and merge-tree lines.
- The live check line had no link, versions or caveat. Replaced with a Tested paragraph: nested lab, release4.3
  extension change (same added lines) copied over the installed file, not an RPM build, not bare metal; the decisive
  journal counts visible (2 updates + 1 removal -> removal only; named disposable 3 both times; no traceback);
  permalink.
- One fold: the qubesd journal of both phases (that is the whole proof; ~25 lines). No timing claimed, so no KSM note.
