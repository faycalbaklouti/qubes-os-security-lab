#!/usr/bin/env python3
"""Run unittest modules and print one "RESULT <status> <test id>" line per test.

The tests of qubesadmin look up a local user when they run as root, so the
user id is faked, as if the tests ran as a normal user.
"""
import os
import sys
import unittest

os.getuid = lambda: 1000


class Result(unittest.TextTestResult):
    def _report(self, status, test):
        print("RESULT", status, test.id())

    def addSuccess(self, test):
        super().addSuccess(test)
        self._report("ok", test)

    def addFailure(self, test, err):
        super().addFailure(test, err)
        self._report("FAIL", test)

    def addError(self, test, err):
        super().addError(test, err)
        self._report("ERROR", test)

    def addSkip(self, test, reason):
        super().addSkip(test, reason)
        self._report("skip", test)


def main():
    runner = unittest.TextTestRunner(
        resultclass=Result, verbosity=0, stream=open(os.devnull, "w")
    )
    suite = unittest.defaultTestLoader.loadTestsFromNames(sys.argv[1:])
    runner.run(suite)


if __name__ == "__main__":
    main()
