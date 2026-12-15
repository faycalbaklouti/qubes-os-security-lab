1. Exiting with status 1 right after printing the unsupported-port error in `Webcam.__init__` (`sender/webcam.py:42`) is the smallest fix for the symptom, and this one-line diff (tree `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`) does only that.

2. `Webcam.__init__` (`sender/webcam.py:25-77`) owns parsing the untrusted `qvc.Webcam` service argument and setting `self.port_id` before starting the service. In the diff, only one place checks or acts on the port ID: `sender/webcam.py:42`, inside the existing unsupported-port branch (`sender/webcam.py:39-42`) added in commit `4dcf565` (https://github.com/QubesOS/qubes-video-companion/commit/4dcf5656a856117111ba21595fa10ff81db635d1). No other file or line in the diff computes, filters, or schedules port selection.

3. Searched all tracked files across `sender/`, `receiver/`, `scripts/`, `core3ext/`, `qubes-rpc/`, `ci/`, and `tests/` for `dev-video0`, `port_id`, `portid`, `untrusted_arg`, and exit calls. No shared port constant or argument-rejection helper exists: literal `dev-video0` appears in `sender/webcam.py:26,39`, `qubes-rpc/services/qvc.WebcamDetach:5`, `scripts/webcam-formats/webcam_formats.py:205`, and `tests/qvctests/integ.py:226,236,272,282`, and the four other invalid-argument checks in `sender/webcam.py` (`:50-52`, `:57-59`, `:62-65`, `:202-204`) plus `sender/service.py:115-127` inline printing to standard error followed by exiting with status 1. In `ci/` and `tests/`, `ci/test-packages/qubesdb.py` is only a pylint stub and `TC_00_QVCTest` in `tests/qvctests/integ.py` is a dom0/openQA `qubes.tests.extra.ExtraTestCase` fixture with no unit-test harness for sender argument rejection (neither `4dcf565` nor merged argument-rejection PR https://github.com/QubesOS/qubes-video-companion/pull/39 added tests there).

4. None: the diff contains one single-line hunk inside an existing branch (`sender/webcam.py:42`) and adds no branches or tests. No tests exercise a guard instead of a behaviour.

5. Nothing changes beyond the bug: operators, defaults (`dev-video0` and zeroed resolution fields), existing integration tests in `tests/qvctests/integ.py`, and public behaviour for empty arguments, bare resolutions, `dev-video0`, `dev-video0` with a resolution, and non-`dev-` malformed arguments all stay unchanged. Only `qvc.Webcam` calls specifying a `dev-*` port other than `dev-video0` change from streaming `/dev/video0` under an untracked `self.port_id` to exiting with status 1 before recording connection state or starting transmission.

BLOCKING: none
NON-BLOCKING: none
CHOICE: n/a
VERDICT: ship
