
import yaml
def matched(filters, matchers):  # verbatim expression from onion-grater match_and_parse_filter() (onion-grater master 347c8f0)
    return [f for f in filters if all(any(val == expected_val or val == "*" for val in f.get(key, [])) for key, expected_val in matchers)]
for name in ("base.yml", "head.yml"):
    fl = yaml.safe_load(open(name))
    loop = matched(fl, [("apparmor-profiles", "unconfined"), ("users", "user")])
    remote = matched(fl, [("hosts", "10.137.0.26")])
    print(name, "loopback client matches default profile:", bool(loop), "| remote client matches:", bool(remote))
