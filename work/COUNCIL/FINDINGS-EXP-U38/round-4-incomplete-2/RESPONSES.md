# Round 4, second run (prose) responses, FINDINGS-EXP-U38

Author of the revision: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; from about 14:33 UTC the same model through the `ai-gateway-anthropic` route, after a provider failure, not a decline).

Result of this run: incomplete. Gemini 4 Neon (0 blocking points, "ready after the non-blocking changes") and Gemini 4 Carbon (0 blocking points, "ready") finished, but both are one family. GPT 6.3 Astra read the norms, the fix proof, the CVE table and the classification table, then its next reply was stopped by OpenAI's content filter ("This content was flagged for possible cybersecurity risk"), so its critique is not counted. This folder is kept as `round-4-incomplete-2`; round 4 runs again on the revised pages.

Outcome codes: A = accepted and fixed in the page, P = partly accepted (what was not taken and why), R = rejected with reason and evidence.

## ai-gateway_gemini_gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| N1 | P08 and P17 rows read as live tests | A. P08: "Basis: a GTK label test in a container." P17: "Basis: zenity tests in a container and on bare metal, without a real file copy." |
| N2 | P11 row names only the restore window | P. Path P11 is backup restore only (`classification/paths.md` of the finder: "Backup restore ... user restores a backup stored in a qube"). The backup window gets its text from the qube that receives a backup, which is not on any of the 17 paths, so it isn't added to the P11 row. Instead the intro of "Paths checked" now says: "So does the error text of the backup window, which verification added: it comes from the qube that receives a backup, and this table has no row for it." |
| N3 | "verified by one other model family" is internal wording | A. "U38-01 had one independent verification. The threat-model folder needs two independent reviews, so the advisory is in folder 02." |
| N4 | Bare "That" | A. "That statement holds for the desktop paths U5 covered." |
| N5 | Pango lead says zenity aborted on "the same span" | A. "zenity aborted on a span with the same attributes". The section "What the logs don't show" already says the zenity text used single quotes. |
| N6 | Eight-word subject in the data README | A. "Next to the lists, the two `facts` files give the release, kernel and Xen version of each machine." |
| N7 | Unformatted literal tokens in the firmware check | A. "The second command must print `cms` and `-verify` on the two lines after `openssl`." |

## ai-gateway_gemini_gemini-4-carbon

| # | Point | Outcome |
|---|---|---|
| N1 | Keep the structural decisions | A. Kept. |
| N2 | Lowercase placeholders | A. The Qubes documentation style writes variables in capitals with underscores (`DOCS.md` section 4). Advisory: `qvm-template info <TEMPLATE_NAME>`, `qvm-template install <TEMPLATE_NAME>`, "Replace `<TEMPLATE_NAME>` with a name from the list, without the angle brackets." Template Manager proof: `qubes-prefs updatevm <QUBE_NAME>`, "where `<QUBE_NAME>` is its name", and `bash qvm-template-cli-check.sh <ROLE>`, "where `<ROLE>` is any label for the log, such as `host-a`". The published script keeps its own usage line (`<role>`), byte for byte. |
| N3 | Advisory lead pronoun after a negated passive; possessive and vague "The tool" in the workaround | A. "The tests did not attempt code execution in dom0. Code execution cannot be ruled out, because ..." and "`qvm-template` also asks qrexec to filter the reply from the UpdateVM before it reaches the terminal." |
| N4 | Audit notes: heavy opening subject; pronoun in the CVE-2026-35189 sentence; 21 against 22 X.Org rows | A. "Qubes OS 4.3.2 runs dom0 on Fedora 41, which reached end of life on 15 December 2025. The image decoders on that path lack published fixes." and "The table has a third row for the same tool, CVE-2026-35189, a denial of service. This audit did not test it, and the row stands as recorded." P01: "A 22nd unfixed record, CVE-2023-5574, has no upstream fix and affects only Xvfb in a multi-screen setup." Checked in `cve-table.tsv`: 22 unfixed `xorg-x11-server` rows, 21 with fixes in 21.1.24 to 21.1.26 and CVE-2023-5574 ("Debian sid status open, no fixed version"; "Xvfb multi-screen (Zaphod) configuration only"). |
| N5 | "shown as typed": nothing was typed, and the stand-in's shell quoting drops the single quotes | A. Confirmed: line 11 of `standin-qubes.TemplateSearch` writes `'''single'''` inside a single-quoted string, so `sh` sends `Plain description with <angles> & single and "double" quotes.`, which is what `qvm-template-cli.log` line 107 and the capture `after-regression-plain-special-chars.png` show. Table row: "plain text with `<`, `&` and double quotes ... shown as sent"; capture list: "`<angles>`, `&` and double quotes shown as sent. The stand-in script meant to send single quotes as well, but its shell quoting drops them, so they were not tested."; reproduce table: "the text shown as sent". The identifier sentence: "The two functions are `qrexec_repoquery()` in qubes-core-admin-client and `do_replace_chars()` in qubes-core-qrexec, read at commits 1fa992e and 71d1121." |
| N6 | Coordinated subject in the data README; pronoun in the Pango proof | A. "Their tests are in the Template Manager proof and the Pango proof." and "The notes of the run say the zenity text used single quotes around the attribute values. The quotes matter because ..." |

## openai_gpt-6.3-astra

No critique: the content filter stopped the run (see above). Nothing to answer. For the next run the round context gives the CVE-table counts with the commands that produce them, so a critic can check them without loading the table's description column, which quotes public CVE texts.

## Checks after this revision

style-check `--kind issue` on the six pages, `render_md.py --check`, `check_index.py` and the patch apply test are run again before round 4 restarts; the results are in the round-4 context.
