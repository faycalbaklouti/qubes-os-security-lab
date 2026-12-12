#!/usr/bin/env python3
"""Send patch-style mails through the local hydroxide SMTP bridge on 127.0.0.1:1025.

Each file is a git format-patch file or a plain "Subject: ..." text file. The first file starts the
thread; the others reply to it. The body is sent byte for byte as text/plain, 8bit, never reflowed.
"""
import argparse
import email
import email.message
import email.policy
import email.utils
import os
import smtplib
import time

BRIDGE_PASS_FILE = "/home/user/.config/hydroxide/bridge.pass"
LOGIN = "uugzozefng@proton.me"


def load(path):
    raw = open(path, "rb").read()
    if raw.startswith(b"From ") and b"\n" in raw:
        raw = raw.split(b"\n", 1)[1]
    return email.message_from_bytes(raw, policy=email.policy.default)


def build(paths, to, cc, subject_replace, from_name, in_reply_to=None, references=None):
    msgs = []
    first_id = None
    refs = list(references or ([in_reply_to] if in_reply_to else []))
    for path in paths:
        src = load(path)
        subject = str(src["Subject"])
        if subject_replace:
            subject = subject.replace(subject_replace[0], subject_replace[1])
        m = email.message.EmailMessage(policy=email.policy.SMTP)
        m["From"] = email.utils.formataddr((from_name, LOGIN))
        m["To"] = ", ".join(to)
        if cc:
            m["Cc"] = ", ".join(cc)
        m["Subject"] = subject
        m["Date"] = email.utils.formatdate()
        mid = email.utils.make_msgid(domain="proton.me")
        m["Message-ID"] = mid
        if first_id:
            m["In-Reply-To"] = first_id
            m["References"] = " ".join(refs + [first_id])
        else:
            first_id = mid
            if in_reply_to:
                m["In-Reply-To"] = in_reply_to
                m["References"] = " ".join(refs)
        m.set_content(src.get_content(), subtype="plain", charset="utf-8", cte="8bit")
        msgs.append(m)
    return msgs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--to", action="append", required=True)
    ap.add_argument("--cc", action="append", default=[])
    ap.add_argument("--subject-replace", nargs=2, metavar=("OLD", "NEW"))
    ap.add_argument("--from-name", default="faycalbaklouti")
    ap.add_argument("--in-reply-to", help="Message-ID the first file replies to (threads the whole set under it)")
    ap.add_argument("--references", nargs="+", help="References of the first file (default: --in-reply-to)")
    ap.add_argument("--out-dir")
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument("files", nargs="+")
    args = ap.parse_args()
    if args.references and not args.in_reply_to:
        ap.error("--references needs --in-reply-to")
    msgs = build(args.files, args.to, args.cc, args.subject_replace, args.from_name,
                 args.in_reply_to, args.references)
    if args.out_dir:
        os.makedirs(args.out_dir, exist_ok=True)
        for i, m in enumerate(msgs):
            with open(os.path.join(args.out_dir, f"sent-{i}.eml"), "wb") as f:
                f.write(m.as_bytes())
    for m in msgs:
        print(f"{'would send' if args.dry_run else 'sending'} {m['Message-ID']} {m['Subject']}")
    if args.dry_run:
        return 0
    password = open(BRIDGE_PASS_FILE, encoding="utf-8").read().strip()
    with smtplib.SMTP("127.0.0.1", 1025, timeout=180) as s:
        s.ehlo()
        s.login(LOGIN, password)
        for m in msgs:
            refused = s.send_message(m)
            print(f"sent {m['Message-ID']} refused={refused}")
            time.sleep(3)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
