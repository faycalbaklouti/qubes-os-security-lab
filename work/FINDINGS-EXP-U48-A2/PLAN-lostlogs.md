# FINDINGS-EXP-U48-A2, revision of 16 Dec: the two serial logs are lost

Problem: the lab host that held the staged proof folders was rebuilt on 16 Dec before the docs loop published them,
and the host that produced the Heads and Anti Evil Maid serial logs can't be reached. Every other file survives
(screenshots, dom0 logs, fwupd matrix logs, scripts, verification files, the patch). The pages approved in council
rounds 1 to 3 cite the two serial logs by line number, so they would link files that don't exist.

## Options

1. Hold the whole publication until the build host is back. Nothing says when that is (its account key is refused
   since 15 Dec), and the user asked for the findings to be published now.
2. Publish without the serial logs and delete every line reference. Loses the only record of the dialog texts
   that the screenshots don't show in full (the long whiptail lines), and the pages would quote text with no file
   behind it.
3. Publish now with one excerpt file per lost log (chosen): the lines the pages cite, exactly as the page checks
   printed them from the full logs earlier on 16 Dec (captured in the lane transcript), with a header that says the
   file is an excerpt, why the full log is missing, that the line numbers are the full log's, and where the print
   cut long lines. The pages keep their line references, point at the excerpt file, and say in one short paragraph
   what was lost. The full logs can be added later from the build host without changing any line number.

## Trade-offs

Option 3 keeps every quoted line backed by a published file and states the evidence tier plainly (an excerpt
recovered from the check's output, not the raw log). Its cost is one more paragraph on three pages and two small
files. The screenshots corroborate every cited dialog except the signing messages and the unpack line, which the
pages now say.

## Maintainers' preference

The tracker's own rules: "Evidence tiers must stay distinct" and "Publish original traces with their scope". An
excerpt labelled as such, with the lost full log named, follows that; an unlabelled quote or a silent deletion
wouldn't. The proof rules ask for raw logs verbatim, which these excerpt lines are, line for line.

## Decision

Option 3. One council prose round on the delta (the earlier item used its three rounds on the text before this
loss), under the item id FINDINGS-EXP-U48-A2-lostlogs.
