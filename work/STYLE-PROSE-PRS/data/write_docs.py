import csv
import json
import os
import sys

OUT = sys.argv[1]
DOCS = sys.argv[2]
os.makedirs(DOCS, exist_ok=True)
S = json.load(open(os.path.join(OUT, "summary.json")))
REPOS = json.load(open(os.path.join(OUT, "repo_stats.json")))
MC = list(csv.DictReader(open(os.path.join(OUT, "maintainer_comments.csv"))))
PRECISION = {}
for row in csv.DictReader(open(os.path.join(OUT, "review_precision_samples.csv"))):
    hit, total = PRECISION.get(row["group"], (0, 0))
    PRECISION[row["group"]] = (hit + int(row["judged_request"]), total + 1)
GH = "https://github.com/QubesOS/"
GS = {name.strip(): st for name, st in S["group_stats"]}
CS = {name: st for name, st in S["commit_group_stats"]}
RS = {name: st for name, st in S["reply_group_stats"]}
NORM = GS["Maintainers and regular contributors, merged (the norm set)"]
MAINT = GS["maintainers, merged"]
REG = GS["regular contributors, merged"]
AIM = GS["Other contributors' AI-disclosed PRs, merged"]
OURS = GS["Ours (faycalbaklouti), all"]
OURSM = GS["Ours, merged"]
CM = CS["Maintainers (merged PRs)"]
CR = CS["Regular contributors (merged PRs)"]
RR = RS["Regular contributors"]
RO = RS["Ours"]
SEC = S["security"]
LO = S["length_outcomes"]
GUI = S["gui_images"]
FX = S["fixup_commits"]
fix_n = sum(v[0] for v in FX.values())
fix_k = sum(v[1] for v in FX.values())


def t3(x):
    return "/".join("-" if v is None else str(v) for v in x)


def L(repo_num, text=None):
    repo, num = repo_num.split("#")
    return f"[{text or repo_num}]({GH}{repo}/pull/{num})"


def short(repo_num):
    r, n = repo_num.split("#")
    r = r.replace("qubes-", "", 1) if r.startswith("qubes-") else r
    return L(repo_num, f"{r}#{n}")


ext_rates = [v["merged_of_closed_pct"] for v in LO["external_human"].values() if v["merged_of_closed_pct"] is not None and v["closed"] >= 20]
ours_long = LO["ours"][">200"]
ours_mid = LO["ours"]["101-200"]
cmd_share = round(100 * S["review_counts"]["command_or_signed"]["all"] / S["review_totals"]["all"])
mentions = RR["mentions_change_pct"]


def group_count(keys):
    rows = [r for r in MC if set(r["cats"].split(";")) & set(keys)]
    ext = [r for r in rows if r["pr_role"] in ("regular", "occasional", "ghost") and r["pr_ai"] == "False"]
    return len(rows), len({r["pr_url"] for r in rows}), len(ext)


REVIEW = [
    ("Fix CI and linters before asking for review", ["ci_lint"],
     [("qubes-desktop-linux-manager#300", "ben-grande", "Please wait for the CI to pass ... to request a review"),
      ("qubes-desktop-linux-manager#239", "marmarek", "I don't want to merge a PR that fails pylint")]),
    ("Simplify, drop duplication, reuse what exists", ["simplify_reuse"],
     [("qubes-core-admin#871", "marmarek", "the code generally feels very verbose"),
      ("qubes-desktop-linux-menu#71", "marmarta", "Please reduce the random overengineering"),
      ("openqa-tests-qubesos#3", "marmarek", "This is redundant to `setup_environ()`")]),
    ("Explain why, in the code or the commit", ["why_rationale", "code_comment"],
     [("qubes-desktop-linux-manager#262", "marmarta", "why is this added?"),
      ("qubes-core-admin#876", "marmarek", "This could use a comment explaining what case it handles"),
      ("qubes-desktop-linux-menu#71", "marmarta", "explain why True/False so that future maintainer doesn't have to check docs every time")]),
    ("Fix the commit message: the why, accuracy, the Fixes line", ["commit_msg"],
     [("qubes-desktop-linux-manager#329", "marmarta", "please add like a line explaining why this is needed to the commit message"),
      ("qubes-desktop-linux-manager#205", "marmarek", "title should be about what the change does, and Fixes tag should be at the end"),
      ("qubes-core-admin#910", "marmarek", "please fill in the commit message (not only PR description)")]),
    ("Handle an edge case or failure path", ["edge_cases"],
     [("qubes-core-admin#876", "ben-grande", "What happens if a second shutdown is called on `domain-pre-shutdown`? Can you write a test"),
      ("qubes-core-admin#867", "marmarek", "I'm not sure what happens if cancel is done during the above")]),
    ("Squash fix-ups, split unrelated changes", ["split_squash"],
     [("qubes-linux-utils#152", "marmarek", "please squash the commits together (avoid broken state in the git history)"),
      ("qubes-core-admin#810", "marmarek", "Can you split this change into separate commit? It's a bit of code churn"),
      ("qubes-core-admin#1006", "ben-grande", "one for the tests before your change")]),
    ("Packaging, dependencies, versions", ["packaging"],
     [("qubes-linux-utils#75", "marmarek", "please don't bump version in a PR")]),
    ("Out of scope: another commit or another PR", ["scope"],
     [("qubes-core-admin#905", "ben-grande", "unrelated change, if valid, should be a separate commit"),
      ("qubes-desktop-linux-manager#308", "marmarek", "but that's for another PR")]),
    ("Add a real unit test", ["add_test"],
     [("qubes-desktop-linux-manager#262", "marmarta", "This function should be covered by tests."),
      ("qubes-desktop-linux-manager#330", "marmarta", "This test just repeats the logic of the function.")]),
    ("Test it on Qubes; screenshots for GUI changes", ["test_real_system", "ui_screenshot"],
     [("qubes-desktop-linux-manager#366", "marmarta", "please test them on an actual Qubes OS machine. For GUI pull requests, put a screenshot"),
      ("qubes-desktop-linux-manager#303", "ben-grande", "Have you tested this PR locally?"),
      ("qubes-desktop-linux-manager#339", "marmarek", "screenshot from CI looks okay, but on real system it's still misaligned")]),
    ("Write the text for us and disclose AI", ["ai_disclosure", "pr_description"],
     [("qubes-core-admin#905", "ben-grande", "reading descriptions feels like a burden, due to repetitiveness"),
      ("qubes-desktop-linux-manager#340", "marmarta", "the commit message / PR description is not written for us"),
      ("qubes-desktop-linux-manager#338", "marmarek", "just a sentence saying it was used, preferably with info what was done with AI and what manually")]),
]


def review_table():
    out = ["| Request | Comments (PRs) | On human contributors' PRs | Real requests in a sample of 10 | Examples |", "|---|---|---|---|---|"]
    for label, keys, ex in REVIEW:
        n, npr, next_ = group_count(keys)
        hit, total = PRECISION["+".join(keys)]
        exs = "; ".join(f"{who}, {short(rn)}: \"{q}\"" for rn, who, q in ex)
        out.append(f"| {label} | {n} ({npr}) | {next_} | {hit} of {total} | {exs} |")
    return "\n".join(out)


def readable_form(key):
    k = key.strip().lower()
    ref = "`QubesOS/qubes-issues#N`" if (k.endswith(" short") or "qubesos/qubes-issues#n" in k) else "issue URL"
    if k.startswith("bare") or "(bare line)" in k:
        return f"{ref} alone on a line"
    if k.startswith("in-sentence") or k == "inside a sentence":
        return "inside a sentence"
    word = k.split(" ")[0]
    target = "QubesOS/qubes-issues#N" if ref.startswith("`") else "<issue URL>"
    return f"`{word.capitalize()} {target}`"


def readable_forms(pairs, n=6):
    merged = {}
    for key, count in pairs:
        label = readable_form(key)
        merged[label] = merged.get(label, 0) + count
    return ", ".join(f"{label} {count}" for label, count in sorted(merged.items(), key=lambda kv: -kv[1])[:n])


def group_row(name, st):
    return (f"| {name} | {st['n']} | {st['empty_pct']} | {t3(st['vis_nonempty'])} | {st['headings_pct']} | {st['lists_pct']} | {st['folds_pct']} | "
            f"{st['test_any_pct']} | {st['issue_pct']} | {st['merge_days'][0] if st['merge_days'][0] is not None else '-'} |")


GROUP_ROWS = [
    ("Norm set: maintainers and regular contributors, merged", "Maintainers and regular contributors, merged (the norm set)"),
    ("Maintainers, merged", "maintainers, merged"),
    ("Regular contributors, merged", "regular contributors, merged"),
    ("Norm set PRs that reference a qubes-issues ticket", "norm set, merged, with a qubes-issues reference"),
    ("Occasional contributors, merged", "Occasional contributors, merged (no AI disclosure)"),
    ("Occasional contributors, closed without merge", "Occasional contributors, closed unmerged (no AI disclosure)"),
    ("Other contributors' AI-assisted PRs, merged", "Other contributors' AI-disclosed PRs, merged"),
    ("of which hippalectryon-0", "of which hippalectryon-0"),
    ("of which other accounts that disclosed AI use", "of which other accounts that disclosed AI use"),
    ("of which accounts flagged for undisclosed AI use", "of which accounts maintainers flagged for undisclosed AI use"),
    ("Ours, all", "Ours (faycalbaklouti), all"),
    ("Ours, merged", "Ours, merged"),
]


def groups_table():
    out = ["| Group | PRs | Empty % | Visible words, non-empty med/p75/p90 | Headings % | Lists % | Folds % | Mentions testing % | Issue ref % | Days to merge, median |",
           "|---|---|---|---|---|---|---|---|---|---|"]
    for label, key in GROUP_ROWS:
        out.append(group_row(label, GS[key]))
    return "\n".join(out)


def repo_table():
    out = ["| Repository | Norm merged | Top author % | Empty % | Visible words, non-empty med/p75/p90 | Lists % | Issue ref % | Body = commit % | Budget target/limit |",
           "|---|---|---|---|---|---|---|---|---|"]
    for s in REPOS:
        if s["budget_source"] != "repo":
            continue
        out.append(f"| {s['repo']} | {s['n']} | {s['top_author_share_pct']} | {s['empty_pct']} | {t3(s['vis_nonempty'])} | {s['lists_pct']} | {s['issue_pct']} | {s['body_is_commit_pct']} | {s['budget_target']}/{s['budget_limit']} |")
    return "\n".join(out)


def budget_table():
    rows = [s for s in REPOS if s["budget_source"] == "repo"]
    rows.sort(key=lambda s: s["repo"])
    out = ["| Repository | Target | Limit | Basis: norm PRs (non-empty), balanced p75/p90 |", "|---|---|---|---|"]
    for s in rows:
        out.append(f"| {s['repo']} | {s['budget_target']} | {s['budget_limit']} | {s['n_nonempty']} PRs, raw p75/p90 {s['vis_nonempty'][1]}/{s['vis_nonempty'][2]} |")
    return "\n".join(out), len(rows)


def commit_table():
    out = ["| Group | Commits | Subject chars med/p90 | `component:` prefix % | No body % | Body words, non-empty med/p75/p90 | Issue line % | Signed-off-by % |", "|---|---|---|---|---|---|---|---|"]
    for name, st in S["commit_group_stats"]:
        out.append(f"| {name} | {st['n']} | {st['subject_len'][0]}/{st['subject_len'][2]} | {st['prefix_pct']} | {st['no_body_pct']} | {t3(st['body_words_nonempty'])} | {st['issue_ref_line_pct']} | {st['signed_off_pct']} |")
    return "\n".join(out)


def reply_table():
    out = ["| Group | Replies | Words med/p75/p90 | In review threads med/p75/p90 | Hours after the maintainer med/p75/p90 | Within 24 h % |", "|---|---|---|---|---|---|"]
    for name, st in S["reply_group_stats"]:
        out.append(f"| {name} | {st['n']} | {t3(st['words'])} | {t3(st['words_thread'])} | {t3(st['lag_h'])} | {st['lag_within_24h_pct']} |")
    return "\n".join(out)


def outcome_table():
    out = ["| Visible words | Human contributors: merged % of closed (n) | Days to merge, median | Other AI-assisted: merged % (n) | Ours: merged % (n) |", "|---|---|---|---|---|"]
    for b in ["0", "1-50", "51-100", "101-200", ">200"]:
        h, a, o = LO["external_human"][b], LO["ai_others"][b], LO["ours"][b]
        f = lambda v: f"{v['merged_of_closed_pct']} ({v['closed']})" if v["closed"] else "-"
        out.append(f"| {b} | {f(h)} | {h['merge_days'][0] if h['merge_days'][0] is not None else '-'} | {f(a)} | {f(o)} |")
    return "\n".join(out)


forms_pr = readable_forms(S["issue_forms_pr"])
forms_commit = readable_forms(S["issue_forms_commit"])
commit_form_counts = {}
for key, count in S["issue_forms_commit"]:
    commit_form_counts[readable_form(key)] = commit_form_counts.get(readable_form(key), 0) + count
bare_commit = commit_form_counts.get("`QubesOS/qubes-issues#N` alone on a line", 0)
fixes_commit = sum(v for k, v in commit_form_counts.items() if k.startswith("`Fixes"))
length_comments = len(S["length_comments_on_human_prs"])
no_pr_repos = len(S["repos_in_inventory_without_prs"])
ai_ratio = round(AIM["vis_nonempty"][0] / NORM["vis_nonempty"][0])
ours_ratio = round(OURS["vis_nonempty"][0] / NORM["vis_nonempty"][0])
human_p90 = max(GS[k]["vis_nonempty"][2] for k in ("Maintainers and regular contributors, merged (the norm set)", "maintainers, merged", "regular contributors, merged", "Occasional contributors, merged (no AI disclosure)"))
H470 = "qubes-manager#470"
pos = S["issue_pos_pr"]
top_prefixes = ", ".join(f"`{k}:`" for k, _ in CM["top_prefixes"][:8])
test_dist = NORM["test"]
rc = S["review_counts"]
good = S["good_reply_stats"]

prs_md = f"""# How Qubes OS developers write pull requests, commits and review replies

This guide describes what the Qubes OS project itself writes and accepts. It is measured on {S['prs']} pull requests from {S['repos_with_data']} QubesOS repositories (up to the 200 most recently updated per repository, collected on 14 Dec 2026), with {S['commits']} of their commits, {S['maintainer_comments']} maintainer comments on other people's PRs and {S['author_replies']} author replies. It is the reference for `qubes-description-quality`; `PROPOSED-CHANGES.md` turns it into rule text, and `data/` holds every table and the scripts (method and limits in section 9).

The norm set is the {NORM['n']} merged PRs of maintainers and regular contributors that carry no AI disclosure. Maintainers ({len(S['maintainers'])} accounts) merged a PR in the data or have member access; regular contributors ({len(S['regulars'])}) have at least two merged PRs. Bots, our account, hippalectryon-0 and AI-assisted PRs are kept out of the norm and compared in section 7. Visible words are the words outside folds, code blocks and link targets, as the skill's D6 filter counts them.

## 1. What the data says

1. Most descriptions are a few sentences. Non-empty norm bodies have a median of {NORM['vis_nonempty'][0]} visible words, p75 {NORM['vis_nonempty'][1]}, p90 {NORM['vis_nonempty'][2]}, and {NORM['empty_pct']}% of bodies are empty. Headings appear in {NORM['headings_pct']}%, lists in {NORM['lists_pct']}%, folds in {NORM['folds_pct']}%.
2. The commit message carries the explanation. {NORM['body_is_commit_pct']}% of PR bodies repeat the first commit's body, {NORM['commits_1_pct']}% of PRs are one commit, and maintainers ask for the reason in the commit message, not only in the PR.
3. Test results are rarely written down: {NORM['test_any_pct']}% of norm bodies mention testing, because CI and openQA run on every PR. When contributors mention it, it is one sentence, often saying what was not tested.
4. Issues are closed by a line: `Fixes QubesOS/qubes-issues#N` or `Fixes: <issue URL>`, last in the commit message, first or last in the PR body. A bare `QubesOS/qubes-issues#N` line refers to an issue without closing it.
5. Security relevance is one sentence that names who controls the input. Maintainers say just as plainly when something is not a security issue.
6. Review replies are a sentence or two in the thread they answer, saying what changed. Authors amend and force-push: merged PRs kept review fix-up commits in {fix_k} of {fix_n} cases.
7. AI disclosure is one sentence. Marek asked for "just a sentence saying it was used, preferably with info what was done with AI and what manually" ({short('qubes-desktop-linux-manager#338')}).
8. Length doesn't decide whether a human contributor's PR is merged ({min(ext_rates)}-{max(ext_rates)}% of closed PRs in every length band), but long AI-written text is what maintainers called hard to read (section 7).

## 2. PR descriptions

### 2.1 Length and structure by group

{groups_table()}

Other contributors' AI-assisted PRs are about {ai_ratio} times the norm length at the median, and ours about {ours_ratio} times. Our {OURSM['n']} merged PRs had a median of {OURSM['vis_nonempty'][0]} words.

### 2.2 By repository

Repositories with at least 15 non-empty norm bodies, the ones that get their own budget; all {S['repos_with_data']} are in `data/repo_table.md`. "Top author %" is the share of the norm PRs written by one person. The budget is the repository's author-balanced p75 and p90 plus 30 words for the two lines only we add (a verification sentence and the disclosure), at least 60/100 and at most 150/200 (`PROPOSED-CHANGES.md`, D2.2).

{repo_table()}

### 2.3 What a body contains

A typical maintainer body is the commit message's reason, often verbatim, then an issue line, and for cross-repository work `Requires:` or `For:` lines with PR links ({short('qubes-core-admin#810')}). Lists appear when a PR makes several separate changes ("Improve it in several ways: 1. ... 2. ... 3.", {short('qubes-core-admin#884')}) or leaves open questions ({short('qubes-core-admin#840')}). Headings are almost absent: {NORM['headings_pct']}% in the norm set against {AIM['headings_pct']}% in other contributors' AI-assisted PRs and {OURS['headings_pct']}% in ours.

How norm bodies show testing: {', '.join(f'{k} {v}%' for k, v in test_dist.items())}. A one-sentence note is the form when there is one: "Untested" ({short('qubes-core-admin#1028')}), "Untested but hopefully obviously correct" ({short('qubes-core-admin-linux#207')}), or what was tested instead ({short('qubes-gui-daemon#138')}). openQA results arrive as a bot comment on the PR and maintainers discuss those.

### 2.4 How maintainers react to long descriptions

{outcome_table()}

For human contributors the merge rate is flat across lengths; longer bodies go with bigger changes and slower merges. None of the {length_comments} maintainer comments about length on human PRs asks to shorten the PR description; they are about code, UI text, documentation and pylint's line length. Marta thanked one contributor "for the detailed and well-made PR and commit description" ({short('qubes-desktop-linux-manager#295')}, 250 words with screenshots) and asked a maintainer for "a full list of what this actually does" on a large, opinionated PR ({short('qubes-desktop-linux-manager#291')}). The complaints are about AI text (section 7). Ours: {ours_long['merged_of_closed_pct']}% of our closed PRs over 200 words were merged ({ours_long['closed']} closed, {ours_long['open']} open), against {ours_mid['merged_of_closed_pct']}% of the {ours_mid['closed']} closed ones between 101 and 200 words.

### 2.5 Issue references and screenshots

In norm bodies the issue line is first in {pos.get('first-line', 0)} PRs and at the end in {pos.get('end', 0)}. Forms in PR bodies: {forms_pr}. In commit messages: {forms_commit}. The bare line is how Marek refers to an issue without closing it. Andrew corrects the form when it can't close the issue: "You must add `QubesOS/qubes-issues` in front of `#10911` because it's a different repo" ({short('qubes-core-admin#825')}).

Screenshots are rare even in GUI repositories: {GUI['with_images']} of {GUI['merged']} merged PRs carry an image, because openQA takes screenshots of every run. They are still required from us: Marta asked us to "test them on an actual Qubes OS machine" and to put a screenshot in GUI PRs ({short('qubes-desktop-linux-manager#366')}), and Marek checked a real system when the CI screenshot looked right ({short('qubes-desktop-linux-manager#339')}).

## 3. Commit messages

{commit_table()}

Subjects say what the change does, in the imperative, without a final period ({CM['period_pct']}% end with one). {CM['prefix_pct']}% of maintainer subjects start with a component prefix, the repository's own: {top_prefixes}. {CM['no_body_pct']}% of maintainer commits have no body; when there is one it is 1-4 lines of why, median {CM['body_words_nonempty'][0]} words. The issue line comes last. Signed-off-by appears in {CM['signed_off_pct']}% (mostly kernel and Xen patches taken from upstream) and tool trailers almost never. Ben's model message for a first-time contributor ({short('qubes-core-admin#883')}):

```
Accept lower case bool strings on utils.parse_bool

Method "qubes.property.bool" also accept these values.

Fixes: https://github.com/QubesOS/qubes-issues/issues/11045
```

He also asked for "a commit title that survives on itself" without the linked page ({short('qubesos.github.io#273')}).

## 4. What maintainers ask for in reviews

{S['review_totals']['all']} comments by maintainers on other people's PRs, {S['review_totals']['external']} of them on PRs by human contributors. {cmd_share}% are bot commands or signed approvals. A comment has a median of {S['reviewer_words']['all'][0]} words (p90 {S['reviewer_words']['all'][2]}); review-thread comments {S['reviewer_words']['thread'][0]}. {S['suggestion_pct']}% contain a GitHub suggestion. The counts come from keyword rules on the comment text without quotes, code and links, and a comment can count in two rows. They are upper bounds: the fourth column says how many of ten random matches were real requests of that kind. Every example was read in full.

{review_table()}

Two more that matter for us: Ben asked an author to answer in the review threads, because "The way you replied in a single post, outside of the review thread, makes it difficult to find" the answers ({short('qubes-desktop-linux-manager#338')}), and Marek asked to state a needed version bump in the PR text instead of changing the file ({short('qubes-linux-utils#75')}).

## 5. Replies and revisions by PR authors

{reply_table()}

Hours are measured from the maintainer comment just before the reply; push times aren't in the data, but the reply usually announces the push. The replies that maintainers answered with an approval, a positive comment or a merge, or that closed the thread, have a median of {good['words'][0]} words (p75 {good['words'][1]}).

- They open with the answer: "Done", "Fixed", or one sentence of what changed and where. {mentions}% name a commit hash or the push. Examples in section 8.
- They answer in the thread, one reply per comment, not in one combined post.
- They amend and force-push. Maintainers asked to squash in {rc['split_squash']['all']} comments, and merged PRs almost never keep "review fixes" commits.
- A disagreement is one reason with evidence, then the author follows the maintainer's call.
- Bumps after two or three silent weeks are one line ("@marmarek Ping, anything left I need to do on this?", {short('openqa-tests-qubesos#52')}).

Our replies run {RO['words'][0]} words at the median, against {RR['words'][0]} for regular contributors.

## 6. Security-relevant PRs

{SEC['norm']} norm PRs mention a QSB, XSA, CVE, attacker, untrusted input or "not a security issue". Their bodies have a median of {SEC['norm_body_words'][0]} visible words (p90 {SEC['norm_body_words'][2]}). {SEC['norm_body_states_pct']}% state the security point in the PR body; the rest only in the commit message. {SEC['norm_not_security_pct']}% say outright that the bug is not a security issue. QSB fixes themselves are not explained in PRs; the bulletin in qubes-secpack carries the impact.

The patterns, each in one sentence:

- Who controls the input: "The remote filename is attacker-controlled, so it needs to be sanitized before displaying it." ({short('qubes-linux-utils#65')}, commit message)
- What the attacker gains: "This made it possible for the malicious VM to hide the border in some cases" ({short('qubes-gui-daemon#189')}, commit message; the PR body only says "See commit messages" and links the issue)
- Why it is not a security issue: "It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0" ({short('qubes-core-vchan-xen#34')}); "Since the source is dom0, this is not a security fix." ({short('qubes-desktop-linux-manager#361')}); "it isn't considered security issue, only functional issue" ({short('qubes-core-agent-linux#667')}).
- How exploitable: "almost certainly not exploitable in practice" ({short('qubes-app-linux-split-gpg#69')}); "no reasonable way I know of for an attacker to trigger this failure" ({short('qubes-core-qrexec#192')}).
- The cost of a trade-off: "Note this does weaken in-VM isolation a bit" ({short('qubes-linux-utils#138')}).

## 7. AI-assisted PRs from other contributors

{AIM['n']} merged PRs from other contributors disclose AI use or come from accounts maintainers flagged for undisclosed use. Their non-empty bodies run {t3(AIM['vis_nonempty'])} words against {t3(NORM['vis_nonempty'])} for the norm; headings {AIM['headings_pct']}% against {NORM['headings_pct']}%, lists {AIM['lists_pct']}% against {NORM['lists_pct']}%, testing mentioned in {AIM['test_any_pct']}% against {NORM['test_any_pct']}%. Their commit bodies run {t3(CS["Other contributors' AI-disclosed PRs (merged)"]['body_words_nonempty'])} words against {t3(CM['body_words_nonempty'])} for maintainers. They are merged when the change is right: hippalectryon-0 has {GS['of which hippalectryon-0']['n']} merged PRs at a median of {GS['of which hippalectryon-0']['vis_nonempty'][0]} words, and Marek wrote "Most are nice, you clearly reviewed what LLM produced before submitting" ([qubes-devel msg06016](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)). Accounts flagged for undisclosed AI use: {', '.join(S['ai_flagged_accounts'])}.

What maintainers said about AI-written text:

- Ben: AI "tends to generate very verbose descriptions, even on changes that are very simple" ({short('qubes-core-admin#905')}).
- Ben, on our PR: "Could you please write the PR description and commit messages instead of making AI do it?" ({short('qubes-core-admin#1006')}).
- Marta: "the commit message / PR description is not written for us" ({short('qubes-desktop-linux-manager#340')}); "we need explanations, not long-winded glyphs signifying nothing" ({short('qubes-desktop-linux-manager#338')}).
- Marek, on our unsolicited review of someone else's PR: "it's really hard to read" ({short('qubes-core-vchan-xen#48')}).

Short AI-assisted text is welcome: on a 68-word description Marta wrote "this is AI assisted, but perfectly concise and doesn't look like an XIX-century novelist wrote it" ({short(H470)}).

Disclosure lines: other contributors put them last, in one sentence, and the merged ones say what the AI did and what the person did, for example "AI assistance was used to investigate the issue, develop the patch, and prepare this pull request" ({short('qubes-builderv2#254')}). Marek's own form is two words, "Disclaimer: LLM-assisted" ({short('qubes-linux-utils#154')}).

## 8. Examples to imitate

Pull request descriptions:

1. {short('qubes-core-admin-client#439')} (marmarek, merged in 2 days). Normal behaviour, the case that breaks it, why the fix is the right one, the fix, `Fixes` line. Why this design: "it doesn't make much sense to force everybody to add both to the policy".
2. {short('qubes-desktop-linux-menu#51')} (DemiMarie). The input, the parser's documented limit, and why there is no security problem: "The worst that can happen is the creation of ill-formed markup that that GLib rejects."
3. {short('qubes-desktop-linux-manager#295')} (ffe4, first-time contributor). Problem, cause, fix, the alternative in one sentence, an honest test note, and a before/after screenshot pair with three lines each. Marta: "thank you for the detailed and well-made PR and commit description!"
4. {short('qubes-core-admin-linux#178')} (Ofenhed). The user's problem, the mechanism in a two-item list, what the PR changes, and the compatibility promise: "this will retain the exact previous behavior unless the user adds `omit_dracutmodules+=" qubes-pciback "`".
5. {short('qubes-gui-daemon#138')} (DemiMarie, 61 words). Effect, likely reason, test scope in one sentence: "it is equivalent to always passing -b as a command-line argument, which I did test".

Review replies (each followed by an approval):

1. {short('qubes-core-qrexec#154')} (DemiMarie), after a change request, the whole reply: "Updated comments to explain that the _pointer_ and _length_ will remain valid, but the _data_ will not."
2. {short('qubes-desktop-linux-i3-settings-qubes#4')} (anadahz), after a design discussion: "Ok in 494cab1 I set `pactl` as the default volume control", with the opt-out kept as a comment.
3. {short('qubes-core-admin-client#410')} (rustybird), answering a design point with evidence and then accepting it: "Nautilus adds `(2)`, and Thunar adds `(copy 1)`."

## 9. Method and limits

- Source: the 200 most recently updated PRs of each repository (fewer where a repository has fewer), with the body, the first five commits, reviews, review threads and comments, and each author's association. Merge state and dates are GitHub's.
- Roles come from the data: maintainers merged a PR or hold MEMBER, OWNER or COLLABORATOR association anywhere in the data; ben-grande is added because his organisation membership is private. Regular contributors have two or more merged PRs without AI disclosure. Deleted accounts ("ghost") are kept out of both.
- AI-assisted: an AI disclosure in the body or commits, an AI account, or an account a maintainer told that AI use looked undisclosed.
- Visible words: the D6 counter with HTML comments removed (templates hide text in comments).
- Review groups: keyword rules on the comment without quoted lines, code and URLs. Ten random comments per group were read and judged (`data/review_precision_samples.csv`); the table shows how many were real requests of that kind, so the counts are upper bounds.
- Reply speed is the time between a maintainer comment and the author's next reply, a stand-in for revision speed, because push times aren't collected.
- {no_pr_repos} of the 162 repositories in the inventory have no PRs; every other one is included.
"""

budget_md, n_budget = budget_table()
ov = S["overall_norm"]

proposed = f"""# Proposed changes to `qubes-description-quality` (D2, D5, D6)

The data in `PRS.md` ({S['prs']} PRs, {S['repos_with_data']} repositories) contradicts three things in the installed skill. First, its baseline: "merged QubesOS PRs have a median of 190 visible words" is the median of our own eight merged PRs (103 to 507 words, `FEEDBACK-ANALYSIS.md` section 2), not the project's. The project's norm is a median of {NORM['vis_nonempty'][0]} words for non-empty bodies (p75 {NORM['vis_nonempty'][1]}, p90 {NORM['vis_nonempty'][2]}). Second, its budgets don't fit the project: the target of 150 words is above the p90 of every human group (at most {human_p90}), and the limit of 250 is above the p90 of other contributors' AI-assisted PRs ({AIM['vis_nonempty'][2]}). Third, it is silent on the commit message, which is where Qubes developers put the explanation. The text below replaces sections D2, D5 and D6 and the second paragraph of section 0. Each rule is followed by its evidence. The user's decisions of 14 Dec stay as they are: full traces folded in PR bodies (one fold per run, outside the budget), the `[kind:priority]` title suffix, and no co-author trailer.

Two items need the user's decision before they go in (section E).

## A. Section 0, second paragraph (replace)

~~~markdown
Project numbers [PRS]: merged PRs by Qubes maintainers and regular contributors have a median of {NORM['vis_nonempty'][0]} visible words when the body isn't empty (p75 {NORM['vis_nonempty'][1]}, p90 {NORM['vis_nonempty'][2]}); {NORM['empty_pct']}% have no body, {NORM['folds_pct']}% use folds, {NORM['headings_pct']}% use headings, and {NORM['body_is_commit_pct']}% just repeat the commit message. Other contributors' merged AI-assisted PRs run {AIM['vis_nonempty'][0]}/{AIM['vis_nonempty'][1]}/{AIM['vis_nonempty'][2]} words. Ours run {OURS['vis_nonempty'][0]}/{OURS['vis_nonempty'][1]}/{OURS['vis_nonempty'][2]}, with folds in {OURS['folds_pct']}% and headings in {OURS['headings_pct']}%. Maintainers called our text hard to read, and AI descriptions in general "very verbose"; nobody asked for more detail.
~~~

Evidence: `PRS.md` 2.1 and 7; {short('qubes-core-admin#905')}, {short('qubes-core-admin#1006')}.

## B. D2, pull request descriptions (replace the whole section)

~~~markdown
## 2. Pull request descriptions (D2)

- **D2.1 Shape.** Plain paragraphs, no headings. A short list only when the PR makes several separate changes or leaves open questions, never with bold labels. [PRS]
  1. What breaks: the user-visible problem, who hits it, when. Sentence 1 names no file, function or variable, unless it is the interface the user or caller sees (a command, an RPC service, a property).
  2. Security grounds (only for a `sec` item), right after paragraph 1, in at most two sentences (D4.1).
  3. Cause and fix: the cause in one sentence, what the change does in behaviour terms, and why this design when a maintainer would ask. With a single commit this is the commit body.
  4. Verification: one sentence saying where it ran, the before and after result, and the one case not tested, if any; then the proof link.
  5. Closing lines: `Fixes QubesOS/qubes-issues#N` when the PR closes the issue, a bare `QubesOS/qubes-issues#N` line when it only relates to it, then the disclosure line, last, on projects that require it.
- **D2.2 Budgets (hard limits).** A repository's budget is its own accepted length (the author-balanced p75 and p90 of non-empty merged bodies by maintainers and regular contributors) plus 30 words for the two lines only we add, the verification sentence and the disclosure, with a floor of 60/100 and a cap of 150/200. The table is in `references/prs-qubes.md`; elsewhere use target 70, limit 100. A `sec` item may add 50 words for its grounds. Parts: what breaks at most 2 sentences, cause and fix at most 3, verification 1 (2 when a limitation changes the merge decision). Folds and screenshots don't count.
- **D2.3 Facts a PR must carry,** each in at most one clause: the user-visible behaviour change beyond the fix, if there is one; the one case a reviewer would assume was tested but wasn't; the issue reference; the proof link. Name a stable release only when the fix should be backported and you checked that it applies.
- **D2.4 Over budget means the PR or the point is wrong.** Split the PR (`qubes-code-quality` C1.5) or find the point; never raise the budget. One exception: a large or opinionated change lists what it does, one line per change, which may be copied from the commit messages.
- **D2.5 Never in the visible text:** headings such as Summary, Changes or Testing. A recap of the commit message when the PR has one commit. Version strings beyond the release and the changed package. Host, lab, kernel or Xen versions and KSM state, unless the claim is about timing or memory. Numbers from other runs. Lists of untested items. "Merges cleanly with #a, #b, #c". Trade-off lists. How the bug was found. The PR's own history. A restated diff. More than 6 lines of tool output. Lab qube names and lane IDs, in folds too (name test qubes by role in private labs, `qubes-code-quality` C4.4; map shared-host names to role names in public excerpts and record the mapping in the proof README).
- **D2.6 Folds.** The full traces stay in the PR body (user decision, 14 Dec; AGENTS.md 6a): one collapsed `<details>` block each for the before run, the after run and the regression check, plus unit or CI output, with the exact commands and their complete output; links to the raw logs come in addition. Each `<summary>` says what that fold proves. No Qubes developer uses folds, so the visible text must stand alone: a reader who opens none still learns what broke, why this fix, and the result.
- **D2.7 GUI changes.** One full-screen before/after screenshot pair, visually checked, with one line under each saying what it shows. The project's own GUI PRs rarely carry images because openQA takes them, but maintainers require them from us. Video only for a sequence stills can't show (AGENTS.md media rules).
- **D2.8 Commit messages.** The commit message is where Qubes developers explain a change; the PR adds the verification sentence and the disclosure. Subject: what the change does, imperative, no final period, about 35-50 characters and at most 60, with a `component:` prefix only when the repository's log uses one, and readable without the linked issue. Body: the why in 1-4 lines (median {CM['body_words_nonempty'][0]} words, p90 {CM['body_words_nonempty'][2]}), wrapped at 72. Last line: `Fixes QubesOS/qubes-issues#N` or `Fixes: <issue URL>` to close the issue, a bare `QubesOS/qubes-issues#N` line to refer to it, never a bare `#N` for another repository. No tool trailers.
- **D2.9 Revisions.** The description always describes the branch as it is now: no "Changes in v2", no "EDIT:". Amend and force-push; no "address review" commits on the branch when you ask for another look. The reply says what changed (D5.2). Edit the description in place and run D6 again after every edit.
~~~

Evidence:

| Rule | What the data shows | Where |
|---|---|---|
| D2.1 no headings, lists only for separate parts | Headings in {NORM['headings_pct']}% of norm bodies (AI-assisted {AIM['headings_pct']}%, ours {OURS['headings_pct']}%); lists in {NORM['lists_pct']}%, for several changes or open items | `PRS.md` 2.1, 2.3; {short('qubes-core-admin#884')} |
| D2.1 sentence 1 | {100 - 16}% of norm first sentences name no code identifier; the rest name the interface (`admin.vm.Stats` in {short('qubes-core-admin#915')}) | `PRS.md` 2.3; `data/pr_features.csv` |
| D2.1 verification in one sentence | {NORM['test_any_pct']}% of norm bodies mention testing; the form is one sentence ("Untested", "which I did test") | `PRS.md` 2.3; {short('qubes-gui-daemon#138')} |
| D2.2 budgets | Non-empty norm bodies {t3(NORM['vis_nonempty'])}; regular contributors {t3(REG['vis_nonempty'])}; other AI-assisted {t3(AIM['vis_nonempty'])}; ours {t3(OURS['vis_nonempty'])} | `PRS.md` 2.1, 2.2; table below |
| D2.2 budgets are reachable | A 68-word AI-assisted description was praised as "perfectly concise" | {short(H470)} |
| D2.3 backport clause only when relevant | 4% of norm bodies mention a backport or release branch | `data/pr_features.csv` |
| D2.4 exception for large changes | Marta asked for "a full list of what this actually does" on a large PR | {short('qubes-desktop-linux-manager#291')} |
| D2.6 visible text stands alone | Folds in {NORM['folds_pct']}% of norm bodies, {OURS['folds_pct']}% of ours | `PRS.md` 2.1 |
| D2.7 screenshots | {GUI['with_images']} of {GUI['merged']} merged GUI-repository PRs have images; Marta requires them from us | {short('qubes-desktop-linux-manager#366')}, {short('qubes-desktop-linux-manager#362')} |
| D2.8 commit messages | Maintainer subjects {CM['subject_len'][0]} characters at the median (p90 {CM['subject_len'][2]}); bodies {t3(CM['body_words_nonempty'])} words; {NORM['body_is_commit_pct']}% of PR bodies repeat the commit body; maintainers ask for the why in the commit | `PRS.md` 3, 4; {short('qubes-desktop-linux-manager#329')}, {short('qubes-desktop-linux-manager#205')}, {short('qubes-core-admin#910')}, {short('qubesos.github.io#273')} |
| D2.1, D2.8 issue line form | In norm commits, `Fixes ...` lines {fixes_commit}, bare `QubesOS/qubes-issues#N` lines {bare_commit}; andrewdavidwong corrects forms that can't close the issue | `PRS.md` 2.5; {short('qubes-core-admin#825')}, {short('qubes-desktop-linux-manager#200')} |
| D2.9 amend and force-push | Review fix-up commits survive in {fix_k} of {fix_n} merged PRs; {rc['split_squash']['all']} maintainer comments ask to squash or split | `PRS.md` 4, 5; {short('qubes-linux-utils#152')} |

### Per-repository budgets for the visible text

Visible words, outside folds, code blocks and link targets. Target is what to aim for; limit is the hard stop of D6 check 1. The basis column shows how many norm PRs set it and their raw p75/p90. Repositories not listed ({S['repos_with_data'] - n_budget} with fewer than 15 non-empty norm bodies, and {no_pr_repos} with no PRs at all) use the overall value, 70/100. A `sec` item adds up to 50 words.

{budget_md}

## C. D5, replies, review answers, cover letters (replace the whole section)

~~~markdown
## 5. Replies, review answers, cover letters (D5)

- **D5.1 Replies.** Put the answer first, in the review thread it belongs to, one reply per comment, never one combined post. A thread reply is at most 30 words, a top-level reply at most 60. At most one reference (link or permalinked line), no recap of the thread, no thanks paragraph. End with `Written with AI assistance.` on projects that require disclosure (`qubes-maintainer-review` 0b.1). Wait at least an hour after a long human post ([#11350]) and 24 h after a code review (`qubes-code-quality` C6.2). For criticism of AI use, give the one reply AGENTS.md describes, once.
- **D5.2 Revision replies.** One sentence: what changed and where, with the commit hash when it helps ("Updated comments to explain that the pointer and length will remain valid, but the data will not."). "Done" is a full answer to a small request. When one push answers several comments, answer each in its own thread.
- **D5.3 Disagreeing.** One reason with the evidence for it, then follow the maintainer's decision.
- **D5.4 Answers to questions.** Give the reference first, then one sentence ("Could you provide a reference to documentation for this?" [R19] gets the link), then the required disclosure line.
- **D5.5 No unsolicited reviews and no bumps.** Don't post review comments on other people's PRs. Don't bump our own PRs: maintainers defer low-priority ones on purpose.
- **D5.6 Mailing-list cover letters.** At most 200 words above `---`: problem, impact, fix, how it was tested, and why there is no Signed-off-by (`qubes-code-quality` C7). The per-version change log goes below `---`.
~~~

Evidence:

| Rule | What the data shows | Where |
|---|---|---|
| D5.1 in the thread | Ben: "The way you replied in a single post, outside of the review thread, makes it difficult to find" | {short('qubes-desktop-linux-manager#338')} |
| D5.1 30 and 60 words | Regular contributors' thread replies {t3(RR['words_thread'])} words, top-level {t3(RR['words_comment'])}; replies maintainers answered well: median {good['words'][0]}; ours {t3(RO['words'])} | `PRS.md` 5 |
| D5.1 timing | Regular contributors reply a median {RR['lag_h'][0]} h after the maintainer ({RR['lag_within_24h_pct']}% within a day); no complaint about slow replies in the data, so our 24 h rule costs nothing | `PRS.md` 5 |
| D5.2 one sentence, commit hash | The three model replies are 11 to 17 words; {mentions}% of replies name a commit or push | {short('qubes-core-qrexec#154')}, {short('qubes-desktop-linux-i3-settings-qubes#4')} |
| D5.3 one reason, then follow | "Nautilus adds (2), and Thunar adds (copy 1)." then approval | {short('qubes-core-admin-client#410')} |
| D5.5 no unsolicited reviews | Our review on another contributor's PR: "it's really hard to read" (marmarek), withdrawn | {short('qubes-core-vchan-xen#48')} |
| D5.5 no bumps | Marek defers low-priority PRs from a high-volume AI-assisted contributor on purpose | [msg06016](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) |

## D. D6, the hard filter (replace the whole section)

~~~~markdown
## 6. The hard filter (D6): run it last, every time

Count visible words (outside `<details>` blocks, fenced code, HTML comments and URL destinations):

```
python3 - body.md <<'PY'
import re, sys
t = open(sys.argv[1]).read()
t = re.sub(r'<!--.*?-->', '', t, flags=re.S)
t = re.sub(r'<details\\b[^>]*>.*?</details>', '', t, flags=re.S | re.I)
t = re.sub(r'```.*?```', '', t, flags=re.S)
t = re.sub(r'\\]\\([^)]+\\)', ']', t)
t = re.sub(r'https?://\\S+', 'URL', t)
print(len(re.findall(r"\\b\\w[\\w'-]*\\b", t)))
PY
```

Every applicable answer must be yes (mark PR-, commit- or issue-only rows n/a on replies). Fix and run the list again after any change. Never post with a known "no".

| # | Check |
|---|---|
| 1 | Visible words within the limit: the repository's PR budget (`references/prs-qubes.md`, 70/100 elsewhere, +50 for `sec` grounds), issue 300, thread reply 30, top-level reply 60, cover letter 200; each part within D2.2 or D3.4 |
| 2 | Sentence 1 (of the Brief summary for issues; n/a for replies) states the user-visible problem and names no file, function or variable except a user-facing interface (D2.1) |
| 3 | Each visible sentence has one reason (S, C, W, T, L, R); sentences without one are gone (D1.2) |
| 4 | No sentence restates the diff or the commit message a second time (D1.5, D2.5) |
| 5 | Verification is one sentence (two with a merge-relevant limitation) naming where it ran, the result and the one untested case (D2.1, D2.3) |
| 6 | One example: 6 output lines, or a 3-row table, or one screenshot pair (D1.3, D2.7) |
| 7 | PR body: no headings, a list only for several separate changes or open questions, no bold-label bullets (unless an external repo's template requires them); an issue uses only its template's headings (D2.1, D3.2) |
| 8 | Full traces folded, one fold per run (1 fold on an issue with a live claim), each summary saying what it proves, raw logs linked; the visible text stands without opening any fold (D2.6, D3.4) |
| 9 | No internal vocabulary anywhere, folds included: lab or host names, lab qube names and lane IDs, "nested lab" unless the result depends on it, KSM unless timing or memory, lanes, judges, model names, audit IDs, our tool names (D2.5) |
| 9a | Every number and claim in the visible text appears on the page it links |
| 10 | No filler hedges or puffery (should, might, appears, robust, comprehensive, ensure) without a reason (D1.5) |
| 11 | A `sec` item has the grounds in at most two sentences with every slot backed by evidence; a `bug` item makes no security claim (D4.1) |
| 12 | Title and closing lines: symptom title (`<= 70` characters before the suffix, Qubes terms, `[<kind>:<priority>]` suffix, the right qubes-issues template), `Fixes QubesOS/qubes-issues#N` or `Fixes: <URL>` only when it closes the issue and a bare `QubesOS/qubes-issues#N` line otherwise, a release named only for a needed backport, and the disclosure line last where required (D2.1, D2.3, D3.2, D3.3, D5) |
| 13 | Commit messages: subject at most 60 characters, imperative, no period, readable alone; body says why in 1-4 lines; issue line last; no tool trailers; no review fix-up commits left on the branch (D2.8, D2.9) |
| 14 | Replies: answer first, in the thread they answer, saying what changed; no review comments on other people's PRs (D5.1, D5.2, D5.5) |
| 15 | Repository tone check done against three recent merged PRs in the same repository (D1.6), and no maintainer-quoted text rewritten (D2.9, D3.8) |
| 16 | 30-second test: from the visible text alone a reader can say what breaks, why this fix (if a PR), and how it was verified (section 0) |
~~~~

Evidence: check 1 from D2.2 and D5.1; check 5 from D2.1; check 7 from the headings and lists rates; check 13 from `PRS.md` 3 and the review requests in `PRS.md` 4; check 14 from {short('qubes-desktop-linux-manager#338')} and {short('qubes-core-vchan-xen#48')}. The HTML-comment line was added to the counter because PR templates hide text in comments that doesn't render.

## E. Decisions for the user

1. **Disclosure wording.** Marek asked for "just a sentence saying it was used, preferably with info what was done with AI and what manually" ({short('qubes-desktop-linux-manager#338')}), and other contributors' merged disclosures say what the AI did. Our standing line is `Written with AI assistance.` (AGENTS.md rule 7). Proposal: keep that sentence as the start of the last line and add one honest clause on what the AI did, for example `Written with AI assistance: the analysis, patch, tests and this text were produced by an AI agent.` This changes a standing rule, so it needs the user's yes.
2. **The release clause.** The installed D2.1 asks every PR to say whether 4.3 is affected and the change cherry-picks. Only 4% of the project's PRs mention a release branch; maintainers decide backports. Proposal (in D2.3 above): name a release only when the fix should be backported. This also touches `qubes-maintainer-review` 0b.8.

## F. Smaller follow-ups outside D2, D5 and D6

- D4.1: keep the four slots of the security-grounds sentence but cap it at two sentences and 50 words; maintainers write it in one sentence (`PRS.md` 6).
- `references/examples.md`: models 1 and 2 are over the new budget for qubes-core-admin only if their verification paragraph stays at three sentences; cut it to one and drop the release clause unless a backport is wanted. Model 5 (revision reply) fits D5.2.
- `qubes-code-quality` C5.1 (commit messages) should carry the D2.8 numbers, so both skills say the same.
- Save `PRS.md` as `references/prs-qubes.md` with the budget table above.
"""

open(os.path.join(DOCS, "PRS.md"), "w").write(prs_md)
open(os.path.join(DOCS, "PROPOSED-CHANGES.md"), "w").write(proposed)
print(len(prs_md.splitlines()), len(proposed.splitlines()))
