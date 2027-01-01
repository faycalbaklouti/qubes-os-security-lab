"""Checks for the qubes-core-agent-linux changes, run against a clone in CLONE.

The firewall worker runs with nft and QubesDB replaced by stand-ins. Without
the patch the tests fail, with it they pass.
"""

import os
import signal
import sys
from unittest import mock

import pytest

CLONE = os.environ["CLONE"]
# QubesDB stand-in for hosts without the Python bindings
STUBS = os.path.join(
    os.environ["REPOS_DIR"], "qubes-core-admin", "test-packages"
)
sys.path[:0] = [STUBS, CLONE]

# pylint: disable=wrong-import-position
import qubesagent.firewall as firewall


def nft_worker(**attrs):
    worker = object.__new__(firewall.NftablesWorker)
    worker.log = mock.MagicMock()
    worker.qdb = mock.MagicMock()
    worker.chains = {4: set(), 6: set()}
    worker.log_error = mock.MagicMock()
    for name, value in attrs.items():
        setattr(worker, name, value)
    return worker


@pytest.mark.parametrize(
    "read_rules",
    [
        mock.MagicMock(side_effect=firewall.RuleParseError("no policy")),
        mock.MagicMock(return_value=[{"action": "accept"}]),
    ],
    ids=["unparsable rules", "rules that nft rejects"],
)
def test_address_stays_handled_when_nft_rejects_every_rule_set(read_rules):
    worker = nft_worker(
        read_rules=read_rules,
        apply_rules=mock.MagicMock(side_effect=firewall.RuleApplyError("nft")),
        update_handled=mock.MagicMock(),
    )

    worker.handle_addr("10.137.0.5")

    worker.update_handled.assert_called_once_with("10.137.0.5")


def test_main_keeps_serving_when_the_connected_ips_cannot_be_loaded():
    worker = nft_worker(
        init=mock.MagicMock(),
        run_firewall_dir=mock.MagicMock(),
        run_user_script=mock.MagicMock(),
        is_custom_persist_enabled=mock.MagicMock(return_value=True),
        sd_notify=mock.MagicMock(),
        cleanup=mock.MagicMock(),
        run_nft=mock.MagicMock(side_effect=firewall.RuleApplyError("nft")),
    )
    worker.qdb.list.return_value = []
    worker.qdb.read.return_value = b"10.137.0.5"
    worker.qdb.read_watch.side_effect = ["/connected-ips", None]
    signals = signal.pthread_sigmask(signal.SIG_BLOCK, set())
    try:
        worker.main()
    finally:
        signal.pthread_sigmask(signal.SIG_SETMASK, signals)

    worker.cleanup.assert_called_once_with()
