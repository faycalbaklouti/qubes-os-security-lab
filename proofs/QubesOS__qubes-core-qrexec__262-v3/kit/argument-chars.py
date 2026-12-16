import string
from qrexec.policy.parser import Rule, StringPolicy

VALID = string.ascii_letters + string.digits + "-._+"
policy = StringPolicy(policy={"__main__": ""})
for arg in (VALID, "+", "a+b", "-x", "._-+", "A" * 64):
    line = "u2f.Authenticate +%s work sys-usb allow" % arg
    Rule.from_line(policy, line, filepath=None, lineno=None)
    print("parses:", line)
