#!/bin/sh
set -x
/srv/lanes/tools/render_md.py /srv/lanes/DOCS-REFRESH-20261218-2114/tracker/README.md --repo-root /srv/lanes/DOCS-REFRESH-20261218-2114/tracker --out /srv/lanes/DOCS-REFRESH-20261218-2114/renders/README/after --tiles light
/srv/lanes/tools/render_md.py /srv/lanes/DOCS-REFRESH-20261218-2114/tracker/advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md --repo-root /srv/lanes/DOCS-REFRESH-20261218-2114/tracker --out /srv/lanes/DOCS-REFRESH-20261218-2114/renders/advisories__02-outside-threat-model-worth-fixing__62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible/after --tiles light
