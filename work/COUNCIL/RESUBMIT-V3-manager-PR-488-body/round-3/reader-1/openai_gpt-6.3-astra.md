1. A compromised UpdateVM or backup qube can get dom0 to decode images embedded in text displayed by Qubes Manager. The change prevents Qt from interpreting that text as markup while preserving the dialogs’ formatting.

2. Users who select an available template or encounter a failed template installation, backup or restore can trigger image decoding in dom0. An SVG crashed the Template Manager on Qubes OS 4.3.2.

3. The dialogs escape markup from the qubes. Template descriptions and restore errors retain whitespace, and failed installations add a red error line without converting the preceding output to HTML.

4. Escaping the markup prevents untrusted text from invoking Qt’s image decoders while retaining the formatting users need.

5. I’d check that every affected dialog treats qube-supplied text literally, including any paths that append text after the initial display. I’d also check that ordinary multiline output and the red error line still render correctly, and that the rebase against #451 preserves both sets of tests.

6. I skimmed these two sentences:

   > The UpdateVM (sys-firewall by default) supplies template descriptions and failed installation output, and the backup qube supplies backup and restore errors.

   > Written with AI assistance: AI models found the bug, wrote the fix, tests and text, ran the CI test commands and tested it on Qubes OS 4.3.2, without manual checks.

7. Yes. The crash establishes a real consequence in the Template Manager. I’d want to see which other dialogs were tested on a live system, how the absence of image decoding was verified, and whether ordinary output still displays correctly.
