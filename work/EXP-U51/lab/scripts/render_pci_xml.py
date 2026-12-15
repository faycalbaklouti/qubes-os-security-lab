import re
import sys

import qubes

app = qubes.Qubes("/var/lib/qubes/qubes.xml")
vm = app.domains[sys.argv[1]]
xml = vm.create_config_file()
for block in re.findall(r"<hostdev.*?</hostdev>", xml, re.S):
    print(" ".join(block.split()))
