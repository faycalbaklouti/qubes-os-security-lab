1. `open-link-confirmation` can pass a browser option through the confirmation dialog as though it were a link. The report shows this with Chromium, Brave and Firefox ESR and explains why adding `--` alone wouldn't fix it.

2. Callers that pass untrusted arguments directly to `open-link-confirmation` or `x-www-browser` can let someone else supply browser options. The report shows Firefox creating a profile. It doesn't establish that Chromium used the supplied proxy or identify an affected caller in a default installation.

3. Not stated. The text points to #6 for the proposed fix.

4. Not stated. It explains why `--` is insufficient, but doesn't describe the approach in #6.

5. Which real callers pass untrusted arguments directly? I'd check that #6 rejects option-like arguments before launching any browser, still opens ordinary links and works with the browser packages shipped in Kicksecure and Whonix. I'd also want a working link in place of `PROOF_URL`.

6. I would have skimmed these sentences:
   - “It is brave-browser's only argument.”
   - “Written with AI assistance: AI models found the bug, ran the container tests and wrote this text; nobody re-ran the steps by hand.”

7. There is no “Testing and verification” section. I'd open “Decisive lines” to check the Firefox profile creation result, since it demonstrates an actual browser action beyond the command line.
