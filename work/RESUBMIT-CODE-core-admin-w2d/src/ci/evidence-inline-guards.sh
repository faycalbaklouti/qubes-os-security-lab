#!/bin/bash
# usage: evidence-inline-guards.sh <checkout>   (prints what the repository itself does about lookups of qubes that may be gone)
cd "$1"
M=$(git rev-parse origin/main)
echo "qubes-core-admin main $M"
echo
echo "== 1. Where a created-by-* tag is read on main (non-test code)"
git grep -n 'partition("created-by-")' $M -- 'qubes/*.py' ':!qubes/tests' | sed "s/^$M://"
echo
echo "== 2. What the two extension modules import from each other or from qubes.ext.utils on main"
git grep -n -E '^(import|from) ' $M -- qubes/ext/admin.py qubes/ext/gui.py | sed "s/^$M://"
echo
echo "== 3. What qubes/ext/utils.py holds on main (its functions) and who imports it"
git grep -n -E '^(async )?def ' $M -- qubes/ext/utils.py | sed "s/^$M://"
git grep -l -E 'qubes\.ext\.utils|from qubes\.ext import utils|ext import utils' $M -- 'qubes/*.py' ':!qubes/tests' | sed "s/^$M://"
echo
echo "== 4. Lookups of a qube by name guarded inline with 'except KeyError' on main (non-test code)"
git grep -n -A2 -E '= (self\.|vm\.)?(app\.)?domains\[' $M -- 'qubes/*.py' ':!qubes/tests' | sed "s/^$M://" | awk '
/domains\[/ {cand=$0; next}
/except KeyError/ && cand != "" {print cand; cand=""; next}
{cand=""}'
echo
echo "== 5. A helper in non-test code that wraps such a lookup and returns a default"
git grep -n -E 'def (get_vm|find_vm|lookup_vm|get_domain|domain_or_none)' $M -- 'qubes/*.py' ':!qubes/tests' | sed "s/^$M://" || true
echo "(VMCollection methods:)"
git show $M:qubes/app.py | awk '/^class VMCollection/,/^class [A-Z][A-Za-z]+Store|^class Qubes\(/' | grep -E '^    def ' | sed 's/(.*//' | tr -s ' ' | tr '\n' ';'
echo
echo
echo "== 6. One maintainer commit that wrote the same guard twice, inline"
git log -1 --format='%h %an %ad %s' --date=short 6dbce8259
git show 6dbce8259 -- qubes/api/admin.py | grep -n -B1 -A4 'self.app.domains\[' | sed -n '1,24p'
