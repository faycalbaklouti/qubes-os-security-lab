import re, sys
new, old, out = sys.argv[1:4]
pat = re.compile(r"^def copy_text_to_qubes_clipboard\(text\):\n.*?(?=^# pylint: disable=invalid-name)", re.S | re.M)
old_func = pat.search(open(old).read()).group(0)
text = pat.sub(lambda _m: old_func, open(new).read(), count=1)
open(out, "w").write(text)
