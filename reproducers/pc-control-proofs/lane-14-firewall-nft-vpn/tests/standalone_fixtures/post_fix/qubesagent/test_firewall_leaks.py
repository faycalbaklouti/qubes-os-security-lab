"""Tests that stopping or restarting qubes-firewall does not leave
forwarded traffic unfiltered."""

import unittest

from qubesagent.test_firewall import NftablesWorker


class TestFirewallLeaks(unittest.TestCase):
    def test_000_stop_keeps_forward_chains(self):
        """cleanup() removes the rules accepting traffic from connected qubes,
        but keeps the tables, whose forward chains drop by default"""
        worker = NftablesWorker()
        worker.cleanup()
        self.assertEqual(len(worker.loaded_rules), 1)
        rules = worker.loaded_rules[0]
        for family in ('ip', 'ip6'):
            with self.subTest(family=family):
                self.assertNotIn(f'delete table {family} qubes-firewall', rules)
                self.assertIn(
                    f'flush chain {family} qubes-firewall qubes-forward\n',
                    rules)

    def test_010_start_replaces_tables_in_one_transaction(self):
        """init() removes the tables kept by a previous run in the same nft
        transaction that creates the new ones"""
        worker = NftablesWorker()
        worker.init()
        self.assertEqual(len(worker.loaded_rules), 1)
        rules = worker.loaded_rules[0]
        for family in ('ip', 'ip6'):
            with self.subTest(family=family):
                self.assertIn(
                    f'table {family} qubes-firewall {{}}\n'
                    f'delete table {family} qubes-firewall\n'
                    f'table {family} qubes-firewall {{\n', rules)


if __name__ == '__main__':
    unittest.main()
