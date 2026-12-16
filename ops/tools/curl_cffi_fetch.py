"""Fetch a URL with a browser TLS fingerprint (curl_cffi) and print it as text.

Usage: ~/.venvs/curl-cffi/bin/python ~/.venvs/curl-cffi/fetch.py URL [--html] [--max CHARS] [--proxy URL]

--proxy (or FETCH_PROXY) routes the request through a SOCKS proxy, for example
socks5h://10.64.0.1:1080 or socks5h://ch-zrh-wg-socks5-001.relays.mullvad.net:1080.
"""
import argparse
import html.parser
import os
import re
import sys

from curl_cffi import requests


class Text(html.parser.HTMLParser):
    SKIP = {"script", "style", "noscript", "svg", "head"}
    BLOCK = {"p", "div", "br", "li", "tr", "h1", "h2", "h3", "h4", "h5", "h6",
             "pre", "blockquote", "section", "article", "table", "ul", "ol", "dt", "dd"}

    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.out = []
        self.skip = 0

    def handle_starttag(self, tag, attrs):
        if tag in self.SKIP:
            self.skip += 1
        elif tag in self.BLOCK:
            self.out.append("\n")

    def handle_endtag(self, tag):
        if tag in self.SKIP and self.skip:
            self.skip -= 1
        elif tag in self.BLOCK:
            self.out.append("\n")

    def handle_data(self, data):
        if not self.skip:
            self.out.append(data)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("url")
    ap.add_argument("--html", action="store_true", help="print raw HTML instead of text")
    ap.add_argument("--max", type=int, default=200000, help="maximum characters to print")
    ap.add_argument("--proxy", default=os.environ.get("FETCH_PROXY"), help="proxy URL, e.g. socks5h://host:1080")
    args = ap.parse_args()
    proxies = {"http": args.proxy, "https": args.proxy} if args.proxy else None
    r = requests.get(args.url, impersonate="chrome", timeout=60, allow_redirects=True, proxies=proxies)
    print("HTTP %d %s" % (r.status_code, r.url), file=sys.stderr)
    body = r.text
    if not args.html and "html" in r.headers.get("content-type", ""):
        p = Text()
        p.feed(body)
        body = re.sub(r"[ \t\r\f\v]+", " ", "".join(p.out))
        body = re.sub(r"\n\s*\n+", "\n\n", body).strip()
    sys.stdout.write(body[: args.max] + "\n")


if __name__ == "__main__":
    main()
