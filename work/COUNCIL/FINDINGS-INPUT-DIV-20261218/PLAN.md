# PLAN: FINDINGS-INPUT-DIV-20261218 (tracker pages for the 18 Dec input-diversion audit)

Problem: the 18 December audit of input diversion in dom0 ran four tracks. Two were checked by a second model family (window managers, dom0 tools) and two were not (GUI daemon, Xorg/X11). The user asked for every result in the public tracker, and the tracker has no page for this audit yet.

## Options

A. One audit notes page plus one proof folder for each verified track, named after its confirmed finding and holding all raw logs and scripts of both runs of that track, with one README section per tested claim. No advisory page.
B. One proof folder per finding and per clean check (WM-01/02, WM-03, WM-04, WM-05, INPDIV-01, prompt guard, input proxy).
C. Option A plus an advisory page for WM-01/02 as `sec:low`, the checker's proposal.

## Trade-offs

- A keeps every log byte for byte: the runs wrote combined JSON and log files that hold several findings each (for example the first WM run's results file holds the focus series, the default-settings checks, the tray, popups and the lock screen). The reader gets one README per track with anchors per claim.
- B would mean splitting those combined files, which breaks "verbatim", or copying them into several folders, which leaves readers unsure which copy is the record.
- C contradicts the brief, which allows an advisory only for a finding that the priority judge rates `sec` and the checker confirmed. The priority judge rated WM-01 and WM-02 `bug:low`, and the dom0 tools checker rated INPDIV-01 `bug:low`.

## Text decisions

- First sentence of the notes page: the audit confirmed no security issue, then the two `bug:low` bugs, then that two areas were not verified.
- One findings table with verdict, tag, where it went and proof link for every finding, including refuted and duplicate ones.
- Unverified GUI daemon and Xorg findings: ID, the finder's proposed tag, the finder's evidence tier, the status with its reason, and where the finder's notes are. No mechanism, no impact (the brief).
- Where the checker corrected the finder, the page says so and follows the checker (INPDIV-01's two corrections, the mistimed two-prompt test, the refuted channel claim).
- Model and provider names only in the model line, as `style-check` requires. Lab qube names stay in the raw logs and out of the READMEs. KSM is stated with the reason it matters.
- The brief asked for links to the finder folders under `work/`. Their names are lane IDs, which `style-check` fails, so the page links the mirror's README and names the folders by the fragments `INPUT-DIV-GUID` and `INPUT-DIV-XORG-X11`.

## Evidence for the preferred form

- Tracker precedent: `docs/audits/exp-u65-2026-12-15.md` with one proof folder holding both runs (`recheck/`), and the published proof READMEs that keep `e2e-*` names in logs and role names in excerpts.
- `qubes-description-quality` D0 and D6, `clear-human-communication`, and the description of tracker pages in the council tool (a tracker page only has to make clear what it is about).

## Choice

Option A.
