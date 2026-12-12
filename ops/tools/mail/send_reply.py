#!/usr/bin/env python3
"""Send one plain-text reply through the local hydroxide SMTP bridge (127.0.0.1:1025).

Sets In-Reply-To/References so the mail threads under an existing message.
"""
import argparse
import email.message
import email.policy
import email.utils
import os
import smtplib

BRIDGE_PASS_FILE = "/home/user/.config/hydroxide/bridge.pass"
LOGIN = "uugzozefng@proton.me"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--to", action="append", required=True)
    ap.add_argument("--cc", action="append", default=[])
    ap.add_argument("--subject", required=True)
    ap.add_argument("--in-reply-to", required=True)
    ap.add_argument("--references", nargs="+", required=True)
    ap.add_argument("--body", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    m = email.message.EmailMessage(policy=email.policy.SMTP)
    m["From"] = email.utils.formataddr(("faycalbaklouti", LOGIN))
    m["To"] = ", ".join(args.to)
    if args.cc:
        m["Cc"] = ", ".join(args.cc)
    m["Subject"] = args.subject
    m["Date"] = email.utils.formatdate()
    m["Message-ID"] = email.utils.make_msgid(domain="proton.me")
    m["In-Reply-To"] = args.in_reply_to
    m["References"] = " ".join(args.references)
    with open(args.body, encoding="utf-8") as f:
        m.set_content(f.read(), subtype="plain", charset="utf-8", cte="8bit")
    os.makedirs(os.path.dirname(args.out), exist_ok=True)
    with open(args.out, "wb") as f:
        f.write(m.as_bytes())
    print(("would send" if args.dry_run else "sending"), m["Message-ID"], m["Subject"])
    if args.dry_run:
        return 0
    password = open(BRIDGE_PASS_FILE, encoding="utf-8").read().strip()
    with smtplib.SMTP("127.0.0.1", 1025, timeout=180) as s:
        s.ehlo()
        s.login(LOGIN, password)
        refused = s.send_message(m)
        print("sent", m["Message-ID"], "refused=", refused)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
