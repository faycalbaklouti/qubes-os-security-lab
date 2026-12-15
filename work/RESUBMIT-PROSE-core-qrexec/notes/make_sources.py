import json
import re
import sys

LINE_RE = re.compile(r"^Models used: (.+)\.$", re.M)
REVIEW_RE = re.compile(r"review by (.+?), text by ")
ROW_RE = re.compile(r"^\| (\S+)(?: \(actual: ([^)]*)\))? \| ok \|")
NAMES = {
    "gpt-6.3-astra": "GPT 6.3 Astra",
    "gemini-4-neon": "Gemini 4 Neon",
    "gemini-4-carbon": "Gemini 4 Carbon",
    "claude-opus-5-5": "Claude Opus 5.5",
    "claude-fable-5-2": "Claude Fable 5.2",
    "claude-fable-5-1": "Claude Fable 5.1",
}
CODE_COUNCIL = ["GPT 6.3 Astra", "Gemini 4 Neon", "Claude Opus 5.5"]


def display(model_id):
    return NAMES[model_id.split("/")[-1]]


def critics(summaries):
    seen = {}
    for name in summaries:
        rows = []
        for line in open(name, encoding="utf-8"):
            m = ROW_RE.match(line)
            if m:
                actual = [a.strip() for a in (m.group(2) or "").split(",") if a.strip() and a.strip() != "-"]
                rows.append({"configured": m.group(1), "answered": [display(a) for a in actual] or [display(m.group(1))]})
        seen[name.split("/")[-2]] = rows
    return seen


def main(body, out, mixes, *summaries):
    text = open(body, encoding="utf-8").read()
    line = "Models used: " + LINE_RE.search(text).group(1) + "."
    in_line = set(re.split(r", | and ", REVIEW_RE.search(line).group(1)))
    rounds = critics(summaries)
    reviewers = set(CODE_COUNCIL)
    for rows in rounds.values():
        for row in rows:
            reviewers.update(row["answered"])
    if in_line != reviewers:
        sys.exit("the review list %s does not match the records %s" % (sorted(in_line), sorted(reviewers)))
    sources = {
        "line": line,
        "finding": {
            "models": ["Gemini 4 Carbon"],
            "scope": "the redirect case only: a caller that names one RemoteVM reaches it after dom0 chose another. The "
                     "failure with no target named was reported by a person, marmarek, in QubesOS/qubes-issues#10914; a "
                     "finding by a person is not in the line.",
            "source": "RESUBMIT-ATTRIB/attribution.json, entry for https://github.com/QubesOS/qubes-core-qrexec/pull/263, "
                      "steps.finding: five records of the audit session 'Deep audit h02 qrexec policy engine' of 1 Dec 2026 "
                      "(model id gemini/gemini-4-carbon, evidence kind transcript) and one record 'none (problem reported "
                      "by a person)'.",
        },
        "verification": {
            "models": ["Claude Fable 5.2"],
            "source": "This revision: lane RESUBMIT-CODE-core-qrexec; its SUMMARY.md model record says every test and live "
                      "run ran in its first attempt before 16:07 UTC on anthropic/claude-fable-5-2. The PR's first commit: "
                      "attribution.json, steps.verification, lane ADV20-REMOTEVM on Claude Fable 5.2.",
        },
        "patch": {
            "models": ["Claude Fable 5.2"],
            "source": "Commit f2ac6b7 (tree ce404c67) by lane RESUBMIT-CODE-core-qrexec on anthropic/claude-fable-5-2 (its "
                      "SUMMARY.md and this queue item's 'models'). The commit it replaces, b545286: attribution.json, "
                      "steps.patch, lane ADV20-REMOTEVM on Claude Fable 5.2.",
        },
        "review": {
            "models": sorted(reviewers),
            "source": "Code: council RESUBMIT-CODE-core-qrexec-263, rounds 1 to 4 (plan, patch, patch, shape), critics "
                      "openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5 in every round "
                      "(each round's SUMMARY.md). Text: council RESUBMIT-PROSE-core-qrexec-263, every critic that answered "
                      "in each round, read from the rows marked ok in each round's SUMMARY.md, with the model that "
                      "actually answered ('text_council_critics' here). A critic that failed or was refused is not a "
                      "review. Earlier reviews of the first commit and of the body it came with: attribution.json, "
                      "steps.review, judge sessions on Claude Opus 5.5.",
            "text_council_critics": rounds,
        },
        "text": {
            "models": ["Claude Fable 5.2", "Claude Opus 5.5"],
            "source": "This lane, RESUBMIT-PROSE-core-qrexec. Claude Fable 5.2 wrote the plan and the text of rounds 1 to "
                      "3 on 14 Dec 2026: every assistant message with content in that transcript is on claude-fable-5-2, "
                      "through the provider anthropic and the gateway route ai-gateway-anthropic, and its 9 turns on "
                      "claude-opus-5-5 ended in an error and wrote nothing. Its attempt at 22:32 UTC that day has only "
                      "error turns and wrote nothing. Claude Opus 5.5 wrote the answers to rounds 3 and 4 and the "
                      "revisions judged in rounds 4 and 5 on 15 Dec 2026, after the writer gate moved the lane: every "
                      "assistant message with content is on claude-opus-5-5, through anthropic and ai-gateway-anthropic, "
                      "and its turns on claude-fable-5-1 ended in an error. No Gemini model answered a turn of this lane. "
                      "Counts in 'transcript_model_mix'. "
                      "The body now on the PR, which this text replaces, was by Claude Fable 5.2 and Claude Opus 5.5 "
                      "(attribution.json, steps.text); no sentence of it is reused.",
            "transcript_model_mix": [ln for path in mixes.split(",") for ln in open(path, encoding="utf-8").read().strip().split("\n")],
        },
        "not_in_the_line": "Gemini 4 Neon answered ten turns of the code lane after a provider error (16:09 to 16:14 UTC on "
                           "14 Dec). Nothing it wrote is part of the commit or of this text (code lane SUMMARY.md). In both "
                           "councils the Gemini models are critics only.",
    }
    json.dump(sources, open(out, "w", encoding="utf-8"), indent=1)
    print(line)
    print("reviewers from the records: %s" % ", ".join(sorted(reviewers)))


if __name__ == "__main__":
    main(*sys.argv[1:])
