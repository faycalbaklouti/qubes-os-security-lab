#!/bin/bash
set -euo pipefail
NAME=${1:?usage: run_dom0_script.sh <name> <local-script> [args...]}
SCRIPT=${2:?}
shift 2
source /srv/e2e/u53/u53_helper.sh
dom0_put "/srv/e2e/u53/$SCRIPT" "/root/e2e-u53/$SCRIPT"
dom0_ssh "bash /root/e2e-u53/$SCRIPT $*" </dev/null
