#!/usr/bin/python3
"""Checks of qubes-g2g-report with a stand-in for the GitLab API and the builder
configuration. The report runs in a scratch copy of the repository, as it
reads templates/ and writes public/ relative to the working directory.

    REPO_DIR=/path/to/qubes-g2g-report python3 g2g_report_harness.py
"""
import contextlib
import io
import json
import os
import re
import shutil
import sys
import tempfile
import unittest
from unittest import mock

REPO = os.environ["REPO_DIR"]
TMP = os.environ.get("VERIFY_TMP") or tempfile.gettempdir()

# A component named for its path that differs from its display name, and a branch in
# the builder configuration with characters that GraphQL does not take in a name
BRANCH = '4.3-fix") { id } #'
SCRIPT = "<script>alert(1)</script>"
GOOD_PATH = "/QubesOS/qubes-comp/-/jobs/1"


class Response:
    def __init__(self, data, ok=True, status=200):
        self._data = data
        self.ok = ok
        self.status_code = status
        self.text = json.dumps(data)

    def json(self):
        return self._data


def job(name, path=GOOD_PATH, text="passed"):
    return {"name": name, "createdAt": "2026-12-01T10:00:00+00:00",
            "detailedStatus": {"detailsPath": path, "text": text}}


def pipelines(ref, path=GOOD_PATH, dist="fc41"):
    return {"nodes": [{"id": "gid://1", "ref": ref, "status": "SUCCESS", "jobs": {"nodes": [
        job(f"r4.2:build:{dist}", path), job(f"r4.2:install:{dist}", path),
        job(f"r4.3:build:{dist}", path), job(f"r4.3:repro:{dist}", path)]}}]}


class FakeGitLab:
    """Answers the two kinds of GraphQL query with data for every alias in the query"""

    def __init__(self, ref=SCRIPT, path=GOOD_PATH, dist="fc41", branch_reply=None, builder_branch=BRANCH):
        self.posts = []
        self.ref, self.path, self.dist = ref, path, dist
        self.branch_reply = branch_reply
        self.builder_branch = builder_branch

    def post(self, url, headers=None, json=None, **kwargs):
        self.posts.append({"url": url, "headers": headers or {}, "json": json, "kwargs": kwargs})
        query = json["query"]
        aliases = re.findall(r"(\w+): pipelines\(", query)
        body = {alias: pipelines(self.ref, self.path, self.dist) for alias in aliases}
        if "group(" in query:
            node = {"name": "qubes-comp", "fullPath": "QubesOS/qubes-comp-renamed", **body}
            return Response({"data": {"group": {"projects": {"nodes": [node],
                             "pageInfo": {"hasNextPage": False, "endCursor": None}}}}})
        if self.branch_reply is not None:
            return self.branch_reply
        return Response({"data": {"project": {"name": "qubes-comp", **body}}})

    def get(self, url, **kwargs):
        # the builder configuration: the component has a branch of its own
        config = f"components:\n- comp:\n    branch: '{self.builder_branch}'\n"
        return mock.Mock(status_code=200, text=config)


def run_report(gitlab_url="https://gitlab.com", token=None, **fake_args):
    """Run generate_report() in a scratch copy. Returns (fake, html, error)"""
    fake = FakeGitLab(**fake_args)
    work = tempfile.mkdtemp(prefix="g2g-", dir=TMP)
    old = os.getcwd()
    try:
        shutil.copytree(REPO, os.path.join(work, "repo"), ignore=shutil.ignore_patterns(".git", "*.svg"))
        os.chdir(os.path.join(work, "repo"))
        os.makedirs("public", exist_ok=True)
        sys.path.insert(0, os.getcwd())
        for name in [m for m in sys.modules if m.startswith("qubes_g2g_report")]:
            del sys.modules[name]
        from qubes_g2g_report.report_builder import ReportBuilder
        error = None
        with mock.patch("requests.post", fake.post), mock.patch("requests.get", fake.get), \
                contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
            try:
                ReportBuilder(gitlab_url, "4.2", "4.3", token).generate_report()
            except RuntimeError as e:
                error = e
        html = ""
        if os.path.exists("public/index.html"):
            with open("public/index.html", encoding="utf-8") as fd:
                html = fd.read()
        return fake, html, error
    finally:
        os.chdir(old)
        sys.path.pop(0)
        shutil.rmtree(work, ignore_errors=True)


class Report(unittest.TestCase):
    def test_normal_report(self):
        fake, html, error = run_report(ref="release4.2")
        self.assertIsNone(error)
        self.assertIn('<a href="https://gitlab.com/QubesOS/qubes-comp">comp</a>', html)
        self.assertIn(f'<a href="https://gitlab.com{GOOD_PATH}"><img src="build_success.svg"', html)
        self.assertIn("release4.2", html)

    def test_html_is_escaped(self):
        fake, html, error = run_report(ref=SCRIPT, dist='fc41"><img src=x onerror=alert(2)>')
        self.assertIsNone(error)
        self.assertNotIn(SCRIPT, html)
        self.assertNotIn("<img src=x onerror", html)
        self.assertIn("&lt;script&gt;alert(1)&lt;/script&gt;", html)

    def test_time_delta_has_no_break_spaces(self):
        fake, html, error = run_report(ref="release4.2")
        deltas = re.findall(r'<span title="[^"]*">\s*([^<]*?)\s*</span>', html)
        self.assertTrue(deltas, "no time since the last job")
        for delta in deltas:
            self.assertIn("&nbsp;", delta)
            self.assertNotIn("&amp;", delta)

    def test_job_path_must_be_a_path(self):
        fake, html, error = run_report(ref="release4.2", path="@evil.example/x")
        self.assertIsInstance(error, RuntimeError)
        self.assertNotIn("evil.example", html)

    def test_gitlab_url_must_be_https(self):
        for url in ["javascript:alert(1)", "http://gitlab.example", "gitlab.example"]:
            with self.subTest(url=url):
                fake, html, error = run_report(gitlab_url=url, ref="release4.2")
                self.assertIsInstance(error, RuntimeError)
                self.assertEqual(fake.posts, [], "no request for a refused URL")


class GitLabApi(unittest.TestCase):
    URL = "https://git.example.org"

    def test_every_request_goes_to_the_given_instance(self):
        fake, html, error = run_report(gitlab_url=self.URL, token="secret-token", ref="release4.2")
        self.assertIsNone(error)
        self.assertGreaterEqual(len(fake.posts), 2, "the list query and the query of a branch")
        for post in fake.posts:
            self.assertEqual(post["url"], self.URL + "/api/graphql")
            self.assertEqual(post["headers"].get("Authorization"), "Bearer secret-token")

    def test_no_request_has_to_wait_for_ever(self):
        fake, html, error = run_report(ref="release4.2")
        for post in fake.posts:
            self.assertIn("timeout", post["kwargs"])

    def test_branch_query_uses_the_full_path(self):
        fake, html, error = run_report(ref="release4.2")
        branch = [p for p in fake.posts if "project(" in p["json"]["query"]]
        self.assertTrue(branch, "no query of a single branch")
        self.assertIn("QubesOS/qubes-comp-renamed", json.dumps(branch[0]["json"]))

    def test_values_are_variables_and_names_are_valid(self):
        fake, html, error = run_report(ref="release4.2")
        self.assertIsNone(error)
        for post in fake.posts:
            query, variables = post["json"]["query"], post["json"].get("variables", {})
            self.assertNotIn(BRANCH, query)
            self.assertNotIn("release4.2", query)
            for alias in re.findall(r"(\S+): pipelines\(", query):
                self.assertRegex(alias, r"^[_A-Za-z][_0-9A-Za-z]*$", "GraphQL name")
            declared = re.findall(r"\$(\w+)\s*:", query)
            used = set(re.findall(r"\$(\w+)", query))
            self.assertEqual(set(declared), used, "variables used and declared")
            for name in declared:
                if name != "pagination_offset":
                    self.assertIn(name, variables, "value of the variable")
        values = [p["json"].get("variables", {}).get("branch_ref") for p in fake.posts]
        self.assertIn(BRANCH, values, "the branch is the value of a variable")

    def test_unknown_project_is_not_a_crash(self):
        fake, html, error = run_report(ref="release4.2", branch_reply=Response({"data": {"project": None}}))
        self.assertIsNone(error)
        self.assertIn("<table>", html, "the report is still made")

    def test_errors_of_a_branch_query_are_reported(self):
        for reply in [Response({"errors": [{"message": "bad"}]}), Response({}, ok=False, status=500)]:
            with self.subTest(reply=reply.text):
                fake, html, error = run_report(ref="release4.2", branch_reply=reply)
                self.assertIsInstance(error, RuntimeError)


if __name__ == "__main__":
    unittest.main(verbosity=2)
