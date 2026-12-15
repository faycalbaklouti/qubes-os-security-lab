#!/bin/bash
date -u +%FT%TZ
timeout 900 qubes-dom0-update -y dummy-psu-sender dummy-backlight-dom0 2>&1 | tail -15; echo "rc=${PIPESTATUS[0]}"
rpm -q dummy-psu-sender dummy-backlight-dom0
date -u +%FT%TZ
