# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11366

Revision after this round: Claude Fable 5.2 (a new run, the new steps, Actual behavior, Additional information, the new title, the proof README), Claude Opus 5.5 (refusal fallback for Fable in the turn that wrote this file: the stand-in sentence in step 2, the model line, and this file).

Two critiques came back (GPT, Neon). Opus 5.5 and Gemini 4 Carbon returned empty answers, so they have no points here.

G = openai/gpt-6.3-astra, N = gemini-4-neon; B = blocking, NB = non-blocking.

## New evidence

The text now rests on a new run by Claude Fable 5.2 (14 Dec, 21:01 UTC, Qubes OS 4.3.2, released `split-gpg2` 1.1.16-1 installed with dnf from the Qubes repository, GnuPG 2.4.9, two new Fedora 44 qubes, removed at the end). The proof folder holds `README.md`, `steps.sh`, `server-setup.sh`, `probe.py`, `run.log` and the first run with buffered output. The fold is byte for byte `run.log`. These files are in this round's context as `new-proof-*`.

## Blocking

- G-B1, the old setup script deleted `~/.gnupg`. Fixed. The steps start from two new qubes, and the text says what the setup script changes: "Use two new qubes. The setup script adds a test key to the default keyring of the server, overwrites its split-gpg2 configuration and shadows its prompt programs." The new `server-setup.sh` deletes nothing; it adds the key with `gpg --quick-gen-key` and `--quick-add-key`.
- G-B2, steps and fold from different experiments. Fixed by the new run: the probe runs once, with request 1 (signing) and request 2 (decryption). There is no second pass and no request C. The fold is the whole log of that run.
- G-B3, "the key must be RSA" and "every request asks". Fixed. Brief summary: "I tested an RSA key with separate signing and encryption subkeys on a server that asks before signing and decrypts without asking." Additional information: "By default the server asks before every request", linked to `load_config` at v1.1.16 (L361, `config.get('autoaccept', 'no')`), then "I didn't test that setting, and I tested only RSA keys."
- G-B4, "a message nobody approved". Fixed: "The signing request was refused at the prompt, and the decryption request returned a valid signature with no prompt." The signing request for the same message was denied in this run, so the signature came only from the decryption request.
- G-B5, incomplete list of omissions. Fixed: the fold is the whole log, nothing left out. In the visible excerpt, `[...]` stands only for lines that are in the fold. The test record (PROOF_URL) has the raw log and the scripts.
- N-B1, steps that are unsafe and don't reproduce the trace. Fixed: step 1 creates two qubes and installs `split-gpg2` in the server; the warning above the steps says what the setup script changes; step 3 gives the policy file and line; step 6 reads `prompts.log`. The stand-in always answers no, and one pass of the probe gives the logged result.
- N-B2, client output and server prompt log spliced together. Fixed: Actual behavior shows the client's two RESULT lines, then the dom0 command `qvm-run -q -p gpg-server 'cat prompts.log'` and its output, so the reader sees where the server log starts. The sentence before the block covers both parts.
- N-B3, fold scope, elisions, two passes, raw-log link and versions. Fixed: the fold is the whole run log, with the template (`fedora-44-xfce`) and `rpm -q split-gpg2 gnupg2` (split-gpg2-1.1.16-1.fc44, gnupg2-2.4.9-16.fc44). No elisions, one pass. The test record link (PROOF_URL) points to the folder with `run.log`.
- N-B4, "review of the first version by unknown". Fixed: the model line lists only the steps behind this text.

## Non-blocking

- G-NB1, keep the title. Changed instead: Claude Fable 5.2 wrote a new title, "Client qube can get split-gpg2 signatures without the signing prompt [sec:mid]". The old title was written by Gemini 4 Carbon and Claude Opus 5.5, and AGENTS.md says submitted text a Gemini model wrote gets a Fable or Opus rewrite before it goes out. The new title has no component prefix, so the title WARN is gone. The queue item carries it as a separate key that the judge can drop, because the brief allows title changes only with a kind change.
- G-NB2, package version. Fixed: the new run used the released package, so the release line is "Qubes OS 4.3.2 (`split-gpg2` 1.1.16-1)", and the code links point to v1.1.16 (7de686c).
- G-NB3, opening and the repeated explanation. Fixed: "A compromised client qube can get a signature from a signing subkey in its split-gpg2 server qube without the signing prompt. It sends a decryption request for that subkey over qrexec, and with RSA the result is a signature." The repeated explanation is gone.
- G-NB4, step wording. Fixed: "separate signing and encryption subkeys"; step 4 names the two files the probe reads. The qube names are set in step 1 ("here `gpg-server` and `gpg-client`") and used as in the run.
- G-NB5, Actual behavior. Fixed: the protocol exchange is only in the fold; the visible block has the two RESULT lines and the prompt log.
- G-NB6, "gpg-agent doesn't check them either". Fixed: "In this test, gpg-agent accepted the signing subkey for decryption."
- G-NB7, the reverse case. Fixed: removed; the new run doesn't test it.
- G-NB8, fold introduction and "L3 Vault". Fixed: "The fold is the whole log of the run." The new key is "Test Key <test@example.org>", and the run used the qube names that the steps use, so there is no substitution to declare.
- G-NB9, checker warnings and model line. Fixed: the title WARN is gone with the new title, and the model line has no "unknown" entry. One WARN is left, S6 on the model line, which is the one-line disclosure; recorded in the lane note.
- N-NB1, summary length and the test sentence. Partly fixed: the appositive and the repeated explanation are gone. The summary keeps five short sentences, because a sec issue gives its four grounds and how common the precondition is in its first lines (D4.1). The past-tense sentence is the "what was shown" ground.
- N-NB2, "which is not the default". Fixed: its own sentence, "Decrypting without asking is not the default."
- N-NB3, step 1 and 2 wording. Fixed: "shadows its prompt programs" above the steps; step 2 says "It also puts stand-ins for the prompt programs in `/usr/local/bin`" (one identifier, style-check W11 gone); step 4 says the files come from the home directory of the server. The probe reads them from the current directory, as in `steps.sh`.
- N-NB4, Additional information. Fixed: present tense for the cause, "I tested only RSA keys", the reverse-direction paragraph is gone, and the fold preface says what the reader sees in the fold.
- N-NB5, the example-config caveat. Fixed: "The example configuration notes that signing and decryption requests 'may be indistinguishable for some key types'", linked to L18 at v1.1.16, followed by why separate subkeys differ.
- N-NB6, title prefix and the verification model. Title replaced (see G-NB1). "verification by Claude Opus 5.5 and Claude Fable 5.2": attribution.json credits Opus 5.5 with the 12 Dec bare-metal verification; Fable 5.2 ran the run in this text (lane transcript).

## Choice

Both critics chose option A of PLAN.md. A is kept, with the fold now from a run of exactly the listed steps.
