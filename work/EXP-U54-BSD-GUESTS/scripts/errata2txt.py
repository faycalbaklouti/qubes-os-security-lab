import html
import re
import sys

page = open(sys.argv[1], encoding="utf-8", errors="replace").read()
parts = re.split(r'<li id="p(\d{3}_[a-z0-9]+)">', page)
for name, body in zip(parts[1::2], parts[2::2]):
    body = body.split("<p>")[0]
    body = body.replace("A source code patch exists which remedies this problem.", "")
    text = html.unescape(re.sub(r"\s+", " ", re.sub(r"<[^>]+>", " ", body))).strip()
    print(f"{name}: {text}")
