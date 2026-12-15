# RESUBMIT-ISSUES-qi-6-11393, round 3 (prose): responses

Written by anthropic/claude-opus-5-5, 15 Dec 2026. RESULT: clean (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; 0 blocking points). Gemini 4 Carbon completed a review of this item for the first time, so the `review by` list must name it; that and the factual points below change the text, and round 4 checks it.

## ai-gateway/gemini/gemini-4-carbon

- NB "This happens" and the interrupted symptom: accepted. "It reports a failure, and the untrusted original stays next to the trusted copy." now follows sentence 1, and the tested scope comes last ("I reproduced it in `/tmp`, a tmpfs in the Fedora 44 template, and on a mounted ext4 image.").
- NB claims from the main-RPM run need a direct link: accepted ("The [test record](...) has every case, including the ext4 image and `--in-place`.").
- NB step 1 as a pasteable command: accepted ("Copy a PDF that converts fine from your home directory: `cp ~/YOUR.pdf /tmp/doc.pdf`").
- NB the review list: accepted ("review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon").

## ai-gateway/gemini/gemini-4-neon

- NB the ext4 example and "This happens": accepted in part. The ext4 case stays as tested scope, last in the summary, with the test record linked for it (Carbon NB).
- NB two names for the template: accepted (Steps say `fedora-44-xfce`, matching the summary's Fedora 44).
- NB "the PDF" with shifting referents, repeated "then": accepted ("when the original and the archive directory are on different filesystems"; "It reports a failure").

## openai/gpt-6.3-astra

- NB "This happens": accepted (see Carbon NB).
- NB "any PDF" could hit the title bug: accepted ("a PDF that converts fine from your home directory").
- NB "`~/QubesUntrustedPDFs` is empty" holds only for an empty archive: accepted ("the converter didn't archive `doc.pdf`").
