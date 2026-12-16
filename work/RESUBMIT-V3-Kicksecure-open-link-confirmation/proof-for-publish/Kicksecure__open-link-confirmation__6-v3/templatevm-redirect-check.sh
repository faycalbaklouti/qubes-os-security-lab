apt-get update -qq >/dev/null; apt-get install -y -qq --no-install-recommends python3 procps >/dev/null 2>&1
mkdir -p /usr/libexec/msgcollector; ln -sf /w/helper-scripts/usr/bin/sanitize-string /usr/bin/sanitize-string
export PYTHONPATH=/w/helper-scripts/usr/lib/python3/dist-packages
printf '#!/bin/sh\necho "DIALOG title=$2" >> /tmp/dialog.log\nexit 0\n' > /usr/libexec/msgcollector/generic_gui_message.py
printf '#!/bin/sh\necho "$1"\n' > /usr/libexec/msgcollector/br_add.py; chmod +x /usr/libexec/msgcollector/*

mkdir -p /run/qubes; touch /run/qubes/this-is-templatevm
printf '#!/bin/sh\nprintf "stand-in called:" >> /tmp/standin.log; for a in "$@"; do printf " [%%s]" "$a" >> /tmp/standin.log; done; echo >> /tmp/standin.log\n' > /usr/local/bin/olc-standin; chmod +x /usr/local/bin/olc-standin
printf '#!/bin/sh\necho /fake\n' > /usr/local/bin/qubesdb-read; chmod +x /usr/local/bin/qubesdb-read
for t in wt-base wt-v3; do
 for args in "https://check.torproject.org/" "-CreateProfile x"; do rm -f /tmp/standin.log /tmp/dialog.log
  HELPER_SCRIPTS_PATH=/w/helper-scripts PATH=/w/helper-scripts/usr/bin:$PATH link_confirmation_vm_open_tool=/usr/local/bin/olc-standin timeout 30 bash /w/$t/usr/libexec/open-link-confirmation/open-link-confirmation $args >/dev/null 2>&1; rc=$?
  echo "$t [$args] rc=$rc standin: $(cat /tmp/standin.log 2>/dev/null || echo NOT-CALLED) dialog: $(cat /tmp/dialog.log 2>/dev/null | tr '\n' ' ')"
 done
done