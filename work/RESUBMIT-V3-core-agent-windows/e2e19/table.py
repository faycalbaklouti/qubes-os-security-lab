import re
import sys

ARMS = [("1-stock", "stock QWT 4.3.0"), ("2-upstream", "`main` + windows-utils#11"), ("3-pr19c", "this commit"),
        ("4-upstream-again", "`main` again"), ("5-stock-again", "stock again")]
CASES = {
    "A-self": ("the logged-on admin `user` asks for `user`", "user"),
    "B-self-null": ("the logged-on admin `user` asks for `(null)`", "(null)"),
    "C-system-null": ("a SYSTEM client asks for `(null)`", "(null)"),
    "D-system-user": ("a SYSTEM client asks for `user`", "user"),
    "E-std-null": ("standard user `e2euser` asks for `(null)`", "(null)"),
    "F-std-user": ("standard user `e2euser` asks for `user`", "user"),
    "G-nullname-null": ("standard user named `(null)` asks for `(null)`", "(null)"),
}
IDENT = {
    "H-ident-self-null": ("`e2euser` asks for `(null)` with identification-level quality of service", "(null)"),
    "I-ident-relay-null": ("`e2euser` holds SYSTEM's identification token from its own pipe and writes the request while impersonating it", "(null)"),
}
SPLIT = "--- the #19 identification-level cases"


def parse_section(text):
    results = {}
    for case, body in re.findall(r"^-- ([A-I]-[\w-]+) :.*?\n(.*?)(?=^-- |^--- |\Z)", text, re.M | re.S):
        ran = re.search(r"handler ran as: (.+)", body)
        write = re.search(r"written while impersonating: failed: (\d+)", body)
        results[case] = {"ran": ran.group(1).strip() if ran else None, "write_error": write.group(1) if write else None}
    passed = {m.group(2): m.group(1) for m in re.finditer(
        r"Received request from client \d+: .*?user '([^']*)', local command '[^']*rv3-who-([A-I]-[\w-]+)\.txt\s*'", text)}
    refused = re.findall(r"checking client identity failed with error (0x[0-9a-fA-F]+): ([^\r\n]*)", text)
    return results, passed, refused


def parse(path):
    text = open(path, errors="replace").read()
    hashes = dict(re.findall(r"^(qrexec-agent\.exe|windows-utils\.dll) sha256=([0-9a-f]{64})", text, re.M))
    head, _, ident = text.partition(SPLIT)
    return hashes, parse_section(head), parse_section(ident)


def cell(case, requested, section):
    results, passed, refused = section
    r = results.get(case)
    if r is None:
        return "?"
    if r["write_error"]:
        return f"client's write refused by Windows (error {r['write_error']}), no request"
    text = r["ran"] if r["ran"] else "did not run"
    user = passed.get(case)
    if user is not None and user != requested:
        return f"passed on `{user}`: {text}"
    if user is None and not r["ran"] and refused:
        code, message = refused[0]
        return f"refused ({message.rstrip('.')})"
    return text


def table(rows, parsed, index):
    print("| Case | " + " | ".join(label for _, label in ARMS) + " |")
    print("|---|" + "---|" * len(ARMS))
    for case, (label, requested) in rows.items():
        cells = [cell(case, requested, parsed[arm][index]).replace("\\", "\\\\") for arm, _ in ARMS]
        print(f"| {label} | " + " | ".join(cells) + " |")


def main(logdir):
    parsed = {arm: parse(f"{logdir}/{arm}.log") for arm, _ in ARMS}
    table(CASES, parsed, 1)
    print()
    table(IDENT, parsed, 2)
    print()
    for arm, _ in ARMS:
        hashes = parsed[arm][0]
        print(f"{arm}: qrexec-agent.exe {hashes.get('qrexec-agent.exe', '?')[:12]}, windows-utils.dll {hashes.get('windows-utils.dll', '?')[:12]}")


if __name__ == "__main__":
    main(sys.argv[1])
