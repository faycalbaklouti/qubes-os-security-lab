#!/bin/sh
cd /srv/qubes-lab/repos || exit 1
ls | wc -l
grep -rIn --include='*.py' -e 'property-pre-set:template' -e 'property-set:template' -e 'property-reset:active_template' -e 'property-set:active_template' -e 'property-pre-set:active_template' . 2>/dev/null | grep -v '/tests/' | grep -v '^./qubes-core-admin/' | cut -c1-220
echo '--- generic property-set:* / property-pre-set:* handlers'
grep -rIn --include='*.py' -e "handler(.property-set:\*" -e "handler(.property-pre-set:\*" -e "'property-set:\*'" -e '"property-set:\*"' . 2>/dev/null | grep -v '/tests/' | cut -c1-220 | head -20
echo '--- client side use of active_template'
grep -rIln --include='*.py' -e 'active_template' . 2>/dev/null | grep -v '^./qubes-core-admin/' | head -40
