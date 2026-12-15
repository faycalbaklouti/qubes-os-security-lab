#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/H-xen-grub-winpv-rfc
cd $D/xen
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=uugzozefng@proton.me
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=uugzozefng@proton.me
git checkout -q -B h/xenstored-a1 xenbits/staging
sed -i '1073s/^\ttalloc_free(conn->in);$/\ttalloc_free(conn->in);\n\tconn->in = NULL;/' tools/xenstored/domain.c
git commit -q -a -F $D/msg-a1.txt
git log -1 --stat --format='%h %an <%ae>%n%B'
mkdir -p $D/security-drafts/xenstored-conn-reset-uaf
git format-patch -q -1 --subject-prefix="PATCH" -o $D/security-drafts/xenstored-conn-reset-uaf
perl scripts/get_maintainer.pl --no-git -f tools/xenstored/domain.c 2>/dev/null
git show --format= | perl scripts/get_maintainer.pl --no-git 2>/dev/null | head