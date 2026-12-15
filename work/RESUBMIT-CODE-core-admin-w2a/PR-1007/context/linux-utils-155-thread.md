### [issue_comments] codecov-commenter (NONE) at 2026-12-09T08:29:44Z

## [Codecov](https://app.codecov.io/gh/QubesOS/qubes-linux-utils/pull/155?dropdown=coverage&src=pr&el=h1&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS) Report
:white_check_mark: All modified and coverable lines are covered by tests.
:white_check_mark: Project coverage is 71.80%. Comparing base ([`caf6beb`](https://app.codecov.io/gh/QubesOS/qubes-linux-utils/commit/caf6beb0f4a54d613d93d2c2e90b0af4d22ecfb3?dropdown=coverage&el=desc&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS)) to head ([`3272160`](https://app.codecov.io/gh/QubesOS/qubes-linux-utils/commit/3272160ced6ab83cdb43549c19b9e0c049f52e13?dropdown=coverage&el=desc&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS)).
:warning: Report is 1 commits behind head on main.

<details><summary>Additional details and impacted files</summary>



```diff
@@           Coverage Diff           @@
##             main     #155   +/-   ##
=======================================
  Coverage   71.80%   71.80%           
=======================================
  Files           7        7           
  Lines        1018     1018           
=======================================
  Hits          731      731           
  Misses        287      287           
```
</details>

[:umbrella: View full report in Codecov by Harness](https://app.codecov.io/gh/QubesOS/qubes-linux-utils/pull/155?dropdown=coverage&src=pr&el=continue&utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS).   
:loudspeaker: Have feedback on the report? [Share it here](https://about.codecov.io/codecov-pr-comment-feedback/?utm_medium=referral&utm_source=github&utm_content=comment&utm_campaign=pr+comments&utm_term=QubesOS).
<details><summary> :rocket: New features to boost your workflow: </summary>

- :snowflake: [Test Analytics](https://docs.codecov.com/docs/test-analytics): Detect flaky tests, report on failures, and find test suite problems.
</details>

### [issue_comments] marmarek (MEMBER) at 2026-12-11T13:39:43Z

This makes `used_swap_diff = used_swap - prev_used_swap` off by one (on the first iteration), but given the threshold is 30MB by default, it isn't really an issue.

### [reviews] marmarek (MEMBER) at 2026-12-11T13:40:07Z state=APPROVED


