#!/usr/bin/python3
# Assemble pr-body.md from pr-body-head.md and the run2 traces (run in the lane dir).
T = "proof/run2/traces/"
blocks = [
 ("Before, 40_bisq: A sees B's new onion and both of B's lookups", "pr16-bisq"),
 ("After, 40_bisq: A sees nothing, B still gets its own events", "fixed-bisq"),
 ("Before, 40_onionshare: A sees B's onion being published", "pr16-share"),
 ("After, 40_onionshare: A sees nothing, B's await_publication completes", "fixed-share"),
 ("Before, known limit check (HSFETCH + SIGNAL NEWNYM)", "pr16-newnym"),
 ("After, known limit check: the control visit is hidden, the watched address is not", "fixed-newnym"),
 ("Regression: browsing through the gateway, before and after", None),
 ("Regression: --complain after the change still passes everything", "fixed-bisq-complain"),
]
out = [open("pr-body-head.md").read().rstrip("\n"), ""]
for title, tag in blocks:
    if tag:
        body = open(T + tag + ".txt").read().rstrip("\n")
        link = "<PROOF_URL>/run2/traces/%s.txt" % tag
    else:
        body = (open(T + "pr16-browse.txt").read().rstrip("\n") + "\n\n"
                + open(T + "fixed-browse.txt").read().rstrip("\n"))
        link = "<PROOF_URL>/run2/traces/"
    out += ["<details><summary>%s</summary>" % title, "", "```", body, "```", "",
            "Raw: %s" % link, "", "</details>", ""]
out += ["Fixes #15", "", "Written with AI assistance."]
s = "\n".join(out) + "\n"
open("pr-body.md", "w").write(s)
print(len(s), "chars")
