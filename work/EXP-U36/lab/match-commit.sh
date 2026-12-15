#!/bin/bash
cd /srv/lanes/EXP-U36/src/qubes-core-admin
declare -A want=(
 [qubes/vm/appvm.py]=8d6c7b21cdcda24ed0f14fe1e54f1215dd52b98f
 [qubes/vm/dispvm.py]=31541326822bb08ca48c758e2011a510238742ea
 [qubes/vm/mix/dvmtemplate.py]=7620ab32df01628faf04ff338311a1fe27c02924
 [qubes/vm/mix/net.py]=23285d66c305f87ac4785e15f8e11dcbf09f8d47
 [qubes/features.py]=f797878f3911c48d272498ea1bcdde7172621a64
 [qubes/api/admin.py]=0c91e83b2ceb9339d7be0b4452d9cf4ec3f7b0cf
 [qubes/api/__init__.py]=2cdf84214b0823bf10e9bbd43f0cb1e4653765f0
 [qubes/api/internal.py]=c4f8ba90d4daa12418562252204418f2171fa0ac
 [qubes/api/misc.py]=fab03124440670f9c56de50ab0f049f9d57c31e1
 [qubes/ext/vm_config.py]=0a2e1e417312786a20d3a93337126140cd85064b
 [qubes/ext/admin.py]=5c13c73b231dabb8ca21e1a107d559ab36d69ddb
 [qubes/vm/qubesvm.py]=1afbd4e91d19f58b28c50a1b793c45ab8699bbfd
 [qubes/app.py]=b36ae2e35470cb4e85b89884a0a851899b3cdd98
 [qubes/vm/__init__.py]=a42d27db442a06e26baa3375c5c9cebc2361fde8
 [qubes/ext/core_features.py]=baaaf1b3f10e952d37d07f2335f452a56f21519e
 [qubes/firewall.py]=0c898739a3f3857748ce0b4461601ae72cc59cb4
)
for c in a9419362 e4f81ba1 0f4b0adb 0958ccbc d6f47cb4; do
  ok=0; bad=""
  for f in "${!want[@]}"; do
    h=$(git show $c:$f 2>/dev/null | sha1sum | cut -d' ' -f1)
    if [ "$h" = "${want[$f]}" ]; then ok=$((ok+1)); else bad="$bad $f"; fi
  done
  echo "$c $(git log -1 --format='%ad %s' --date=short $c) : $ok/${#want[@]} match; differ:$bad"
done
echo "--- commits between e4f81ba1 and main"
git log --oneline e4f81ba1..origin/main | cat
echo "--- whonix addon"
cd ../qubes-core-admin-addon-whonix
for c in origin/main origin/release4.3; do echo "$c $(git rev-parse --short $c) $(git show $c:qubeswhonix/__init__.py | sha1sum | cut -d' ' -f1) $(git show $c:version)"; done
