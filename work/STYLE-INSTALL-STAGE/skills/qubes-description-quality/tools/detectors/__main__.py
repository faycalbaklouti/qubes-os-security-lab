import argparse
import sys

from . import detect_all


def line_col(text, offset):
    line = text.count("\n", 0, offset) + 1
    col = offset - (text.rfind("\n", 0, offset) + 1) + 1
    return line, col


def main():
    ap = argparse.ArgumentParser(prog="python -m detectors",
                                 description="Print style warnings for a text (warnings only, never pass or fail).")
    ap.add_argument("file", help="text file, or - for stdin")
    ap.add_argument("--kind", choices=("markdown", "commit", "rst"), default="markdown")
    ap.add_argument("--type", dest="text_type", default=None,
                    choices=("commit_subject", "commit_body", "pr_description", "review_comment", "pr_reply",
                             "issue_body", "issue_comment", "documentation"))
    ap.add_argument("--level", choices=("high", "all"), default="all")
    args = ap.parse_args()
    text = sys.stdin.read() if args.file == "-" else open(args.file, encoding="utf-8").read()
    for w in detect_all(text, kind=args.kind, text_type=args.text_type):
        if args.level == "high" and w.level != "high":
            continue
        line, col = line_col(text, w.start)
        quote = " ".join(w.quote.split())
        quote = quote if len(quote) <= 70 else quote[:67] + "..."
        hint = f" -> {w.rewrite}" if w.rewrite else ""
        print(f"{line}:{col} {w.code} [{w.level}] {w.check}/{w.sub}: \"{quote}\"{hint}")


if __name__ == "__main__":
    main()
