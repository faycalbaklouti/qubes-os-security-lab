#!/bin/bash
W=/srv/qubes-lab/runs/EXP-U25-ver; cd $W/src/qubes-lvm2 || exit 1
echo "### main: files"; git ls-tree --name-only origin/main | head -60
echo "### main .qubesbuilder"; git show origin/main:.qubesbuilder 2>/dev/null
echo "### main: patches about filter"; git ls-tree --name-only origin/main | grep -i -E "filter|patch"
echo "### release4.2: files"; git ls-tree --name-only origin/release4.2 | head -40
echo "### release4.2 global_filter patch"; git show origin/release4.2:lvm2-set-default-global_filter.patch 2>/dev/null | head -120
echo "### main global_filter patch (if any)"; git show origin/main:lvm2-set-default-global_filter.patch 2>/dev/null | head -80
echo "### main log"; git log --format='%h %cI %s' origin/main | head -15
echo "### release4.2 log"; git log --format='%h %cI %s' origin/release4.2 | head -8
