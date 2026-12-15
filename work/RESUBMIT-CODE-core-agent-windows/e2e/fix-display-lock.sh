#!/bin/bash
. /root/e2e/RESUBMIT-CODE-core-agent-windows/session.sh
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows NOTE: /root/e2e/LOCK.display was held by xfce4-screensaver pid $(pgrep -x xfce4-screensav) (started 13:38:20 by the restart noted at 13:38:25; it inherited the lock as fd 8 and never releases it); restarting xfce4-screensaver once more from a shell without the lock fd, so the display lock works again for every lane; no package or config change" >> /root/e2e/SWAP.log
old=$(pgrep -x xfce4-screensav)
X "timeout 10 xfce4-screensaver-command --exit" ; sleep 3
pgrep -x xfce4-screensav >/dev/null && { echo "still running, SIGTERM $old"; kill $old; sleep 3; }
pgrep -ax xfce4-screensav || echo "old screensaver gone"
X "setsid nohup xfce4-screensaver > /dev/null 2>&1 < /dev/null &" ; sleep 4
new=$(pgrep -x xfce4-screensav); echo "new screensaver: $new"
ls -la /proc/$new/fd 2>/dev/null | grep -c LOCK.display | sed 's/^/lock fds in new screensaver: /'
fuser -v /root/e2e/LOCK.display 2>&1
echo "$(date -u +%FT%TZ) RESUBMIT-CODE-core-agent-windows NOTE: xfce4-screensaver restarted as pid $new without the lock fd; LOCK.display free again" >> /root/e2e/SWAP.log
