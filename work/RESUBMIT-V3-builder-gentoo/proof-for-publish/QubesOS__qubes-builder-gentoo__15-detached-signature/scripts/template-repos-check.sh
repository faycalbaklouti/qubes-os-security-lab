#!/bin/bash
# Which templates do the R4.3 template repositories list, and is a Gentoo one among them?
# usage: template-repos-check.sh
echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
for r in templates-itl templates-itl-testing templates-community templates-community-testing; do
    url="https://yum.qubes-os.org/r4.3/$r/rpm/"
    page=$(curl -s "$url")
    echo "### $url"
    echo "templates: $(grep -o -i 'qubes-template-[a-z0-9-]*-4\.' <<< "$page" | sed 's/-4\.$//' | sort -u | tr '\n' ' ')"
    echo "gentoo templates listed: $(grep -c -i 'template-gentoo' <<< "$page")"
done
