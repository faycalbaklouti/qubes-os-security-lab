#!/usr/bin/env python3
"""
Defensive invariant verification for EXP-U2-05:
qubesadmin.storage.Pool.ephemeral_volatile must parse string "False"/"True"
from admin.pool.Info instead of bool("False") == True.
"""
import unittest
import qubesadmin.tests


class TestExpU2Finding05(qubesadmin.tests.QubesTestCase):
    def test_pool_ephemeral_volatile_false_and_true(self):
        self.app.expected_calls[("dom0", "admin.pool.List", None, None)] = (
            b"0\x00pool-off\npool-on\n"
        )
        self.app.expected_calls[("dom0", "admin.pool.Info", "pool-off", None)] = (
            b"0\x00driver=lvm_thin\nname=pool-off\nrevisions_to_keep=2\n"
            b"ephemeral_volatile=False\n"
        )
        self.app.expected_calls[("dom0", "admin.pool.Info", "pool-on", None)] = (
            b"0\x00driver=lvm_thin\nname=pool-on\nrevisions_to_keep=2\n"
            b"ephemeral_volatile=True\n"
        )
        self.assertFalse(
            self.app.pools["pool-off"].ephemeral_volatile,
            "Pool.ephemeral_volatile returned True when admin.pool.Info reported ephemeral_volatile=False!",
        )
        self.assertTrue(self.app.pools["pool-on"].ephemeral_volatile)


if __name__ == "__main__":
    unittest.main(verbosity=2)
