REPLACE "One more failure comes from our code: `system_tests_dispvm`." WITH "Our code also broke `system_tests_dispvm`." because the active voice gets to the failure faster.
REPLACE "a preloaded disposable that is still starting" WITH "a preloaded disposable during startup" because the timing is the same.
REPLACE "the qube that qubesd no longer tracks fails the teardown of every later test in the job" WITH "the qube qubesd no longer tracks breaks teardown for every later test in the job" because it shortens the explanation without narrowing the impact.
REPLACE "during the start" WITH "during startup" because it says the same thing more directly.
REPLACE ", and I'm running the dispvm tests on it now." WITH ". I'm running the dispvm tests on it." because the present tense already conveys that testing is underway.
REPLACE "Do you want it as a release4.3 PR, or would you rather revert qubes-core-admin#1005 there?" WITH "For release4.3, would you prefer a PR or a revert of qubes-core-admin#1005?" because both options apply to the same branch.
REPLACE "The backup restore failures are as said earlier:" WITH "Backup restores fail because" because the reference to the earlier explanation adds nothing.
REPLACE "onion repo not reachable over Tor" WITH "onion repo unreachable over Tor" because one word expresses the same failure.
