# Responses, council T11050-UNLOCK-reply round 1 (plan)

Attempt 1 (14:15-14:30 UTC): only GPT 6.3 Astra answered; both Gemini critics returned no text. Its points and
answers are in ../round-1-attempt-1/RESPONSES.md. Attempt 2 (14:35-14:47 UTC, with council-context.md): three valid
critiques, 6 blocking points (the same 3 from each Gemini critic). All three critics chose B. Answers:

## Blocking
1. Test matrix overstated: the two "within about 4 s" checks ran only with xss-lock running (Gemini 4 Neon,
   Gemini 4 Carbon). Accepted. PLAN.md now keeps the four reported scenarios (run with xss-lock running and
   stopped) apart from the two quick checks (xss-lock running only). The reply names only the four reported
   scenarios with "each with xss-lock running and with it stopped"; the quick checks stay on the proof page.
2. "VM" reads as a qube, while locking runs in dom0 (both Gemini critics; GPT 6.3 Astra non-blocking). Accepted.
   The reply says "a default Qubes OS 4.3.2 install in a QEMU/KVM virtual machine", so the whole system,
   dom0 included, ran there. No internal lab terms.
3. Disclosure incomplete and format-unsafe (both Gemini critics). Accepted. The disclosure is the reply's own
   last line, ends with a period, and names every step and model from the lane transcripts and the council
   records: tests by Claude Fable 5.1 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra,
   Gemini 4 Neon and Gemini 4 Carbon.

## Non-blocking
4. Cover both reported symptoms, not only the double prompt (both Gemini critics). Accepted after checking the
   evidence: frames taken about three times a second after every passphrase entry and every resume
   (proof logs/frame-classes.txt) never show one lock screen replacing the other. The reply says unlocking
   "went straight back to the desktop, without switching between the lock screens". The lid-close path the
   report mentions stays in the limitation clause.
5. Semicolons, passives, identifiers in sentence 1 (both Gemini critics). Accepted: sentence 1 has no
   identifier, the reply has no semicolon, the actions are in plain words, and `xss-lock` is the only code span.
6. One limitation clause with cohesion, hardware and settings together (both Gemini critics). Accepted in this
   form: "default ... install" carries the settings in the test sentence, and one clause names the missing lid
   switch and real GPU. A list of untested items would break D6 row 5.
7. Name the mistake (GPT 6.3 Astra). Accepted: "I misread the report: my test above only checked whether the
   screen locks on sleep."
8. Observed result instead of "so not reproduced" (GPT 6.3 Astra). Accepted: "Unlocking always took one
   passphrase", then "So I couldn't reproduce it".
9. One permalink, no inline trace or fold; trace, extra lock requests and the menu run stay on the page
   (GPT 6.3 Astra, Gemini critics). Accepted: PROOF_URL is replaced by the publisher's commit permalink.
10. One reply, no question, no PR offer, no diagnosis (GPT 6.3 Astra). Accepted.
11. Word-count target and run counts in the plan (Gemini 4 Neon, Carbon). Accepted: removed from PLAN.md; the
    reply has no counts or versions.
12. Preference evidence without links, and the PR-reply median applied to a triage comment (Gemini 4 Neon).
    Accepted: PLAN.md links marmarek's comment and names the qubes-issues triage-reply norms as the reference.
