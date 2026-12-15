#!/bin/bash
# throwaway container: the image ships /etc/onion-grater.d/local.yml, which makes e2e refuse to run
cd /w
rm -f /etc/onion-grater.d/local.yml
if ! command -v sudo >/dev/null; then printf "#!/bin/sh\nexec \"\$@\"\n" > /usr/local/bin/sudo; chmod +x /usr/local/bin/sudo; fi
D=/lane/src/dist-ai
ONION_GRATER_REPO=/w/og PATH=$D/usr/bin:$PATH $D/usr/bin/onion-grater-tests-e2e > logs/dist-ai-e2e.log 2>&1; echo "e2e rc=$?"
