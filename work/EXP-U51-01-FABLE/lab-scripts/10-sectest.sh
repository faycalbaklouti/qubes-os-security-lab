#!/bin/bash
date -u +%FT%TZ
timeout 900 qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only 2>&1 | tail -40; echo "check-only (current + security-testing) rc=${PIPESTATUS[0]}"
date -u +%FT%TZ
