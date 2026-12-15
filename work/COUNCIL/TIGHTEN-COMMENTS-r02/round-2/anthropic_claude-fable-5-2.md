BLOCKING: none

NON-BLOCKING:
- W9, one term for two things in the mechanism paragraph: "from the firewall to the resolver" is the DNS server, then "every reply on that port goes to the firewall's resolver" is the firewall's own DNS client. The firewall console also calls 10.139.1.1 "DNS primary resolver". | "During a lookup by the firewall, every reply on that port goes to the firewall's own DNS client." The fold's line 4 stays verbatim.
- T7/W4, "That client then sees a `dsthost=` name, possibly from another qube's rules, and its address." is stated as an observed event, but the harness only shows the translation. The linked question-239-point3.md at `66c4a7f1` has no sentence saying what leaks (I fetched it: no "dsthost", no "another qube"). PLAN row 10 skips this claim. | State it as what the reply is, which holds by construction: "That reply carries the `dsthost=` name the firewall looked up, possibly from another qube's rules, and its address." Add the same sentence to the proof page at the next tracker refresh.
- "against about 64,500 ports" is not in the posted comment, and RULES says the rewrite adds no claim. PLAN row 11 doesn't list it. | Keep it (W8): it is on the linked page and it is the denominator that gives 625 its meaning. Add it to PLAN row 11. If the judge reads the RULES line literally, drop those five words; the sentence stands without them.
- The three trace folds are gone and the comment reaches them only through "README.md ... says where the raw logs are". `traces-244.md` exists at `66c4a7f1` (84,694 chars, the same three folds). | Link it directly in place of the "says where" clause: "[traces-244.md](.../traces-244.md) has the console and capture output of the #239 cases."
- T7, the lead's "When the name in a `drop dsthost=` rule doesn't resolve, the firewall now drops the packet" is contradicted three paragraphs later (NXDOMAIN: "#244 ignores the rule"). palainp's own split in the PR text is "the domain does not exist" against "the query fails". | "When the lookup for a `drop dsthost=` name fails, the firewall now drops the packet instead of skipping the rule."
- T2/W7, "#244 treats the unresolved rule as matching any destination": the antecedent sits in a table cell, and the claim holds only for `drop` rules, as the paragraph's last sentence shows. W9: "the qube's traffic" beside "the client's DNS" elsewhere. | "#244 treats an unresolved `drop dsthost=` rule as matching any destination" and "all of the client's traffic".
- W7 (reversed)/W2, "Ignoring the rule relies on the SOA record": a gerund subject that repeats the previous main clause. | "This relies on the SOA record that resolvers put in those answers."
- "so the final `drop` drops its traffic": "drop drops", and "its" has two candidates (the rule, the client). | "so that traffic falls to the final `drop`, as on main."
- "I checked the port check": the word is repeated. | "I reproduced the port check, the late reply and the refusal with mirage-nat 3.1.0 in a harness (...)."
- W7, "I ran both builds on bare-metal Qubes OS 4.3.2": "both builds" comes before the table that names them. | "I ran main and #244 on bare-metal Qubes OS 4.3.2."
- T2, the paragraph starting "With default rules" changes subject six times (regression, build, hash, merge, two links). S2: "so did `dsthost=` rules with DNS answering and a rule change while the firewall ran" puts a 14-word subject after the verb. | Split after the merge sentence, with the order regression, merge, then build and links. Rewrite: "With the normal netvm, `dsthost=` rules with DNS answering and a rule change on the running firewall also worked on both." Merge the build sentences: "The image I built from `60482a73` with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR."
- "close, but the leak goes the other way" reads as a reversed direction (B to A); the next two sentences say a different reply leaks. | "close, but a different reply leaks." Lowest priority: the phrase is the posted wording and the proof page uses it.
- "HTTP and UDP to 198.51.100.7" in the NXDOMAIN paragraph against "HTTP and UDP echo" everywhere else (W9). | "HTTP and UDP echo".
- I could not re-read the live thread past our comment (GitHub API rate-limited, HTML fetch truncated at 50 KB). | The judge's re-read before the edit decides whether anything was quoted or answered.
- No change needed on these, checked:
  - All three linked pages are byte-identical to the records at `66c4a7f1`, and every other number and fact in the comment is on them.
  - Style-check exits 0. Its W7 INFO on "It answered DNS" passes, because the antecedent is the previous main clause's subject. Its S2 INFO is a seven-word subject.
  - The comment has no lab qube or host names, headings, bold labels or dashes.
  - The test answer comes first, then the answer to "Right?". Both were asked in one post, so one reply fits Ben's point in desktop-linux-manager#338 (PRS.md section 4).
  - The untested item is one sentence ("I didn't try the collision on a live firewall"), the form PRS.md section 2.3 and SECURITY-WRITING section 4 describe.
  - The one-sentence disclosure matches Marek's request in desktop-linux-manager#338 (PRS.md section 1, point 7). It is correct once this review counts as Claude Fable 5.2's answer.
- Trade-offs, with the side the maintainers would take:
  - Folded traces against links: links. Norm PRs use no folds (PRS.md section 2.1), palainp asked only to "try out the fixes", and the traces stay reachable, more so with the direct `traces-244.md` link.
  - Length (764 visible words) against completeness: keep the content. He asked two direct questions, and the two side effects (an unresolved `drop` rule blocks all of the client's traffic; NXDOMAIN without SOA does the same) bear on the merge. The only cuts left are the merges above.
  - Identifiers against words in the mechanism (W11): words, as written, with `My_nat.free_udp_port` and `My_dns.read` kept as the two places he must find.

CHOICE: n/a. The artifact offers no options. The plan's option C (one three-row table, one harness fold, links) is the one the maintainers would take, with the direct `traces-244.md` link added.

VERDICT: ready after the non-blocking changes
