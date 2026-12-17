#!/usr/bin/python3
import sys

from qrexec.utils import get_system_info


def main():
    domains = get_system_info()["domains"]
    for name in sys.argv[1:]:
        entry = domains.get(name)
        if entry is None:
            print(f"SYSINFO {name}: not listed")
            continue
        print(
            f"SYSINFO {name}: type={entry.get('type')} "
            f"default_dispvm={entry.get('default_dispvm')} "
            f"template_for_dispvms={entry.get('template_for_dispvms')} "
            f"tags={sorted(entry.get('tags', []))}"
        )


if __name__ == "__main__":
    main()
