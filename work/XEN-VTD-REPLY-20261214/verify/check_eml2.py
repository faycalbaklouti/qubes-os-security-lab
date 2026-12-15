
import email, email.policy, sys
def body_of_file(p):
    raw = open(p, "rb").read()
    if raw.startswith(b"From ") and b"\n" in raw:
        raw = raw.split(b"\n", 1)[1]
    return email.message_from_bytes(raw, policy=email.policy.default).get_content()
for eml, src in zip(sys.argv[1::2], sys.argv[2::2]):
    m = email.message_from_bytes(open(eml, "rb").read(), policy=email.policy.default)
    print("==", eml.split("/")[-3], "|", m["Subject"])
    print("   To:", m["To"], "| Cc:", m["Cc"])
    print("   In-Reply-To:", m["In-Reply-To"], "| References:", m["References"])
    got = m.get_content().replace("\r\n", "\n")
    print("   body identical after CRLF->LF:", got == body_of_file(src))
