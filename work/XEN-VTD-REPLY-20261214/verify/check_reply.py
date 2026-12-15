
import re, sys, json, subprocess, email, email.policy, os
lane = "/srv/lanes/XEN-VTD-REPLY-20261214"
mails = open(lane + "/XEN-VTD-REPLY-20261214.mails.txt", encoding="utf-8").read()
jan = mails.split("===== INBOX #61", 1)[1].split("===== Sent #125", 1)[0]
jan_body = jan.split("Message-ID: <c822ed52-ed27-4331-9a6f-3371bd00fd97@suse.com>", 1)[1].strip("\n")
jan_lines = [l.rstrip() for l in jan_body.splitlines()]
reply = open(lane + "/out/reply/reply.txt", encoding="utf-8").read()
hdr, body = reply.split("\n\n", 1)
problems = []
quoted = own = 0
for n, line in enumerate(body.splitlines(), 1):
    if line.startswith(">"):
        quoted += 1
        inner = line[1:]
        if inner.startswith(" "):
            inner = inner[1:]
        if inner.startswith(">") and not inner.startswith("> "):
            inner = "> " + inner[1:].lstrip() if inner[1:].strip() else ">"
        if inner.rstrip() not in jan_lines and inner.strip() != "":
            problems.append("quote line %d not verbatim in Jan's mail: %r" % (n, line))
    else:
        own += 1
        if len(line) > 72:
            problems.append("own line %d longer than 72: %d" % (n, len(line)))
        if line != line.rstrip():
            problems.append("trailing whitespace line %d" % n)
for bad in ["\u2014", "\u2013", "Good catch", "That said", "happy to", "In summary", "delve", "leverage", "robust", "comprehensive", "Claude", "Gemini", "Opus", "GPT", "Fable", "Signed-off-by:", "Tested-by:"]:
    for n, line in enumerate(body.splitlines(), 1):
        if bad in line and not line.startswith(">"):
            problems.append("banned or risky text %r in own line %d" % (bad, n))
nonascii = [ (n, l) for n, l in enumerate(body.splitlines(), 1) if any(ord(c) > 127 for c in l)]
print("quoted lines:", quoted, "own lines:", own)
print("non-ascii lines in body:", nonascii)
print("PROBLEMS:", len(problems))
for p in problems: print("  ", p)
