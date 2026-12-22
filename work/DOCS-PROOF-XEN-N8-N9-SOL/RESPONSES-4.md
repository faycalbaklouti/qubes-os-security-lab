# Prose council, round 4

Gemini 4 Neon returned `clean` with zero open reader points on
`dbd782383ae4a1a9cf0d71c410224342653087b541c69831d70ee75b6e6a6b19`.
Neither the cut pass nor the author changed the patch.

- Keep the vchan lead's plain explanation of the fix. The cut pass
  proposed removing it as repeated detail. The next paragraph explains
  the mechanism and adds the source-only print-path finding, a
  different level of detail.
- Keep the logs byte-for-byte identical to the published files. Git
  binary patch encoding preserves their mixed line endings and
  whitespace; the applied files are readable text. The author checked
  the resulting bytes and compared the quoted output to the logs.
- Keep the HypFS debug-write caveat. The record shows no change in the
  setting, but not why. The page does not count it as proof of a
  changed setting or infer a failed write from those two values.
- The documents report the archived runs, not a new reproduction
  procedure or a fix design review. They link the historical proof;
  no new source changes, harnesses, or claims about other errno paths
  are included. The missing stock debug run, source-only checks and
  payload limits stay explicit rather than being inferred away.
- Keep the two pages standalone and leave the archive and root index
  untouched. The encoded hyphen decodes to the archived path at the
  pinned commit. The local render checker does not fetch external URLs.
- Keep the HypFS excluded-run note because the original record
  documents that exclusion and the note prevents those runs from
  being counted in the totals. Keep the short totals fold as the
  exact-output counterpart to the table.
- Keep the shared environment, privilege limits and model attribution
  in both pages. A reader may arrive at either page on its own. The
  folded table gives the full recorded provenance and the last line
  names the tester, page writer and reviewer.

The council command received three screenshot paths. Its staging
copies context by basename, so only the last `desktop-light.png`
survived in the council input folder. All three desktop views, both
phone views, and the other rendered variants remain in the lab lane's
`renders/`. The reader reviewed the exact unmodified documentation
diff; no claim is made that the council saw every screenshot.
