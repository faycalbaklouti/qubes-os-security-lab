import re, sys
for name in sys.argv[1:]:
    t = open(name).read()
    t = re.sub(r"<details><summary>(.*?)</summary>.*?</details>", lambda m: "[fold: %s]" % m.group(1), t, flags=re.S)
    print("=" * 20, name)
    print(t)
