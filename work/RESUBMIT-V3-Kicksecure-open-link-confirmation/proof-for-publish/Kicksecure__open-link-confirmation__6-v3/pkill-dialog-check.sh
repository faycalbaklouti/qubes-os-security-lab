apt-get update -qq >/dev/null; apt-get install -y -qq --no-install-recommends python3 procps >/dev/null 2>&1
mkdir -p /usr/libexec/msgcollector; ln -sf /w/helper-scripts/usr/bin/sanitize-string /usr/bin/sanitize-string
export PYTHONPATH=/w/helper-scripts/usr/lib/python3/dist-packages
printf '#!/bin/sh\necho "DIALOG title=$2" >> /tmp/dialog.log\nsleep 300\n' > /usr/libexec/msgcollector/generic_gui_message.py
printf '#!/bin/sh\necho "$1"\n' > /usr/libexec/msgcollector/br_add.py; chmod +x /usr/libexec/msgcollector/*
rm -f /tmp/dialog.log
HELPER_SCRIPTS_PATH=/w/helper-scripts PATH=/w/helper-scripts/usr/bin:$PATH open_in_tool_bin=true bash /w/wt-base/usr/libexec/open-link-confirmation/open-link-confirmation -CreateProfile x >/dev/null 2>&1 &
sleep 4; pkill -f generic_gui_message.py; sleep 3; cat /tmp/dialog.log; pkill sleep; wait; echo done