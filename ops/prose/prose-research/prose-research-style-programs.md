# Prose clarity programmes: what organisations did, and what the evidence shows

Research notes for an LLM-assisted pipeline that writes PR descriptions, bug reports, commit messages, review replies, list mail and advisories for Qubes OS, Xen and Linux maintainers. All pages were fetched on 15 Dec 2026.

## Bottom line

Few programmes measured whether their writing rules worked. The measured results that exist are about readers and reviewers, not about rule lists. Concise, objective text tested much better with users (NN/g, 1997). Preference for plain language rose with education, to 86% among people with law degrees (Trudeau, 2012). Reviewers mainly need the problem, the motivation and the facts to reproduce (Bettenburg 2008, Ram 2018). Of eight recommended PR-description elements, only a code explanation and a request for a specific kind of feedback were linked to merging (Pirouzkhah 2026). Templates had mixed effects (Li 2023), and model compliance falls as the number of instructions grows (IFScale 2025).

The prose-linter programmes (GitLab, Red Hat, Elastic, Grafana, Canonical) publish their rollout design but no effect data. Their shared design: only a few near-certain checks block, judgement rules are warnings or suggestions, new rules start non-blocking, only changed text is linted, and each rule has tests. The writing programmes that lasted (GOV.UK, the US Army pamphlet, Google's and Microsoft's short guides) keep a short core on top of a long reference and rely on a second reader who did not write the text.

Method: quotes are copied from the fetched pages. PDFs were converted with pdftotext, so line breaks and hyphenation are normalised. "No date shown" means the page carries no date. Vendor demos and self-reports are labelled as such.

## Part 1: fifteen sources in depth

### 1. Vale: splitting a style guide between a linter and an AI reviewer

Source: Vale documentation ("AI review" and "Agents" guides) and the Vale blog post "Introducing Voices" by Joseph Kato.

URL: https://docs.vale.sh/guides/ai-review ; https://docs.vale.sh/guides/agents.md ; https://vale.sh/blog/voices

Date: AI review page modified 2026-11-28 (page metadata); blog 2 September 2026; Agents page no date shown.

Mechanism: sort every rule by whether it needs a reader. "Go through your style guide one rule at a time, and ask whether a person could check it without reading for meaning." Pattern rules go to the linter, which blocks only at error level. Everything else goes to an advisory reviewer that gets the linter's results: "Run the reviewer as an advisory comment, and give it Vale's results so it doesn't spend its review on what Vale has already reported." Rules move both ways: when "The reviewer makes the same comment again and again", the check becomes a rule; when people switch a rule off "more often than they act on it, the check needs judgment. Lower it to suggestion, or take it out and add it to the reviewer's instructions." (ai-review). For model-written drafts, a house style is derived from a corpus of accepted writing: "A rule belongs in the style when it reports nothing in the corpus and reports the drafts you would reject." Revision has a stop rule: "Have it stop after three passes and report what is still out." (agents)

How it was kept usable: blocking checks must be deterministic, because "A check that blocks a merge has to give the same answer every time, or people learn to re-run it until it passes and then switch it off." (ai-review). The guide's example metric rule is a suggestion, and the guide warns that "prose padded to move a number is worse than a number that is out." Instruction files for agents should be "short enough to be read on every turn." (agents)

Evidence of effect: vendor demo, one draft, no controlled study. The blog says the model reviewer "missed the two sentence-length alerts, because counting words is something a rule does perfectly and a model does badly", while it added judgement calls no rule could make. Misses found by the model were turned into rules: "Each escape became a pattern, committed with a test that proves it matches, and it has been enforced for everyone since."

Transferable to us: re-sort our rule list into regex-checkable rules and reader rules, hand the checker's findings to the critic, and turn repeated critic comments into tested regex rules.

### 2. GitLab documentation: severity tiers and a noise budget

Source: GitLab Docs, "Vale documentation tests", and the Vale rule files in gitlab-org/gitlab.

URL: https://docs.gitlab.com/development/documentation/testing/vale/ ; rule list https://gitlab.com/api/v4/projects/gitlab-org%2Fgitlab/repository/tree?path=doc/.vale/gitlab_base (and `gitlab_docs`), example rule https://gitlab.com/gitlab-org/gitlab/-/raw/master/doc/.vale/gitlab_base/Wordy.yml

Date: no date shown; rule files read from master on 15 Dec 2026.

Mechanism: three levels with different reach. Errors are "For branding guidelines, trademark guidelines, and anything that causes content on the documentation site to render incorrectly", warnings "For general style guide rules, tenets, and best practices", and suggestions "For technical writing style preferences that may require refactoring". Only errors fail CI ("build pipelines, where error-level rules are enforced"); warnings show in the merge request diff; suggestions show in editors only. New rules come in as warnings: "If there are too many issues to fix in a single merge request, add the rule at a warning level. Then, fix the existing issues in follow-up merge requests. When the issues are fixed, promote the rule to an error."

How it was kept usable: an explicit noise budget. "It’s tempting to add a Vale rule for every style guide rule. However, we should be mindful of the effort to create and enforce a Vale rule, and the noise it creates." and "If the rule is too subjective, it cannot be adequately enforced and creates unnecessary additional warnings." The commit hook shows errors only, and "The default branches have no Vale errors, so any errors listed here are introduced by the commit to the branch." Readability is advisory: "The score is not an exact science". My count of the 71 rule files on master: 34 error, 25 warning, 10 suggestion, 2 unset. Judgement rules (Wordy, SentenceLength, ReadingLevel) are suggestions; certain ones (Substitutions, Repetition such as "the the") are errors. One term list is split by certainty: SubstitutionWarning covers terms that "should not be used at GitLab, but can't be flagged as errors".

Evidence of effect: none published.

Transferable to us: give each checker rule a level, let only near-certain rules FAIL, add new rules as WARN and promote them after a clean run over past texts, and keep length and readability numbers as information.

### 3. Red Hat: a Vale onboarding strategy built around false positives

Source: "Vale at Red Hat" user guide, index and contributor guide.

URL: https://redhat-documentation.github.io/vale-at-red-hat/user-guide.html ; https://redhat-documentation.github.io/vale-at-red-hat/ ; https://redhat-documentation.github.io/vale-at-red-hat/contributor-guide.html

Date: no date shown.

Mechanism: the RedHat style "is mandatory for Red Hat products" (index). The rollout steps, under headings such as "Start small" and "Focus on errors": "To onboard a collection of repositories, start by the repository with the smallest word count." "Report only errors. Don’t report warnings and suggestions." "Use the results to identify the rule creating the most errors, and work on that rule." The sample CI script lints only added or modified files (`git diff --name-only --diff-filter=AM`), and the sample GitHub Action uses `filter_mode: diff_context` with `--minAlertLevel=error` ("Run Vale on only the changes.").

How it was kept usable: false positives are expected and fed back: "The RedHat style has been thoroughly tested on a corpus of 113000 words. You can expect false positives when applying the style to a new corpus. Consider contributing to the style." Each rule ships with `testinvalid` and `testvalid` fixtures (contributor guide).

Evidence of effect: none published.

Transferable to us: lint only the text that changed, start a new rule set on the smallest artefact type, fix the noisiest rule first, and keep a must-pass and a must-fail fixture for every rule.

### 4. proselint: precision over recall

Source: proselint philosophy document and README; Pacer and Suchow, "Linting science prose and the science of prose linting", Proc. 15th Python in Science Conf. (SciPy 2016).

URL: https://raw.githubusercontent.com/amperser/proselint/main/docs/philosophy.md ; https://raw.githubusercontent.com/amperser/proselint/main/README.md ; https://suchow.io/assets/docs/pacer2016proselint.pdf

Date: philosophy text is an excerpt of website posts from 2014-06-10; paper 2016.

Mechanism: "Existing tools for improving prose raise so many false alarms that their advice cannot be trusted." The aim is advice that can be followed without checking: "Better to be quiet and authoritative than loud and unreliable." Rules are scored with a "lintscore" that punishes false alarms: "Better to say nothing than to say the wrong thing."

How it was kept usable: every check can be switched off individually or per file (README, check selection). Development "begins at the lowest levels of the hierarchy and builds upwards" (paper), starting with detectable usage errors and leaving meaning-dependent ones.

Evidence of effect: self-evaluation on the authors' own corpus: "Proselint’s false discovery rate of 1 false positive to 10 true positives was 20× better than the next best tool, Microsoft Word, which had a false discovery rate of 2 false positives to 1 true positive." The measurement was later dropped: "for lack of an open corpus, we are currently unable to keep track of the lintscore." Nothing on whether writing improved.

Transferable to us: track each regex rule's false-alarm rate on maintainer-accepted texts and drop or demote rules that miss a precision bar.

### 5. Linux kernel: problem first, transient notes below the cut

Source: kernel documentation: "Submitting patches", the tip tree handbook, "Reporting issues", and the checkpatch page.

URL: https://docs.kernel.org/process/submitting-patches.html ; https://docs.kernel.org/process/maintainer-tip.html ; https://docs.kernel.org/admin-guide/reporting-issues.html ; https://docs.kernel.org/dev-tools/checkpatch.html

Date: no date shown (current documentation build).

Mechanism: lead with the problem and its impact. "Convince the reviewer that there is a problem worth fixing and that it makes sense for them to read past the first paragraph." "Even if the problem was spotted during code review, describe the impact you think it can have on users." The body is written for a later reader and "should make sense to a competent reader who has long since forgotten the immediate details of the discussion". Material for the moment goes after the `---` line: "Other comments relevant only to the moment or the maintainer, not suitable for the permanent changelog, should also go here." Logs are trimmed, because "Copying the full dmesg output verbatim, however, adds distracting information like timestamps, module lists, register and stack dumps." The tip tree wants "the context, the problem and the solution in separate paragraphs and this order", since "Changelogs written in abstract words are more precise and tend to be less confusing than those written in the form of novels." For issue reports the top is written last: "Once you wrote this main part, insert a normal length paragraph on top of it outlining the issue and the impact quickly. On top of this add one sentence that briefly describes the problem and gets people to read on." The reason given: developers "often just take a few seconds to skim a mail before deciding to move on or look closer."

How it was kept usable: length is a signal to split the change, not to trim words: "If your description starts to get long, that’s a sign that you probably need to split up your patch." The tip handbook teaches with original changelogs next to an "Improved version". The linter is advisory: "Checkpatch is not always right. Your judgement takes precedence over checkpatch messages."

Evidence of effect: none in these documents.

Transferable to us: write the commit body as problem, impact and fix for a "competent reader"; put test logs, version history and notes for the maintainer below `---` (or in the PR's folded test section); build reports bottom-up: details, one impact paragraph, one sentence, then the title.

### 6. Google engineering practices: CL descriptions

Source: "Writing good CL descriptions", Google eng-practices.

URL: https://google.github.io/eng-practices/review/developer/cl-descriptions.html

Date: no date shown.

Mechanism: a description answers "What change is being made?" and "Why are these changes being made?" The first line must work alone: "the first line should stand alone, allowing readers to skim through code history much faster." The body names weak points: "If there are any shortcomings to the approach, they should be mentioned." Bad descriptions are listed by name: "“Fix bug” is an inadequate CL description."

How it was kept usable: the same advice covers machine-written text ("Some CLs are generated by tools. Whenever possible, their descriptions should also follow the advice here."), and the description is re-checked at the end: "CLs can undergo significant change during review. It can be worthwhile to review a CL description before submitting the CL, to ensure that the description still reflects what the CL does."

Evidence of effect: none.

Transferable to us: re-check or regenerate the description against the final diff before every push, and require one sentence on the approach's shortcomings.

### 7. Chromium: author accountability when agents write

Source: Chromium docs "Accountability of Authors and Reviewers in the Age of Agents" and "Contributing to Chromium".

URL: https://chromium.googlesource.com/chromium/src/+/HEAD/docs/accountability.md ; https://chromium.googlesource.com/chromium/src/+/HEAD/docs/contributing.md

Date: no date shown.

Mechanism: the cost shift is stated plainly: it is "resulting in a shifting of engineering costs from authors (who we have lots of, and tend to get the most credit for the work) to expert reviewers (who are harder to come by), resulting in an unsustainable burden on our project." Authors should "Avoid overly verbose code, tests, and commit messages that obscure a change's purpose." and leave "concise notes for reviewers (particularly on larger changes) covering: Overall concept and structure of the change. Areas where the reviewer's expertise is most needed. Notable alternatives that were considered, when applicable. Risk assessment, calling out any behavior changes". Test instructions get their own footer: "If there are instructions for testers to verify the change is correct, include them with the Test: tag" (contributing.md).

How it was kept usable: reviewers get a stock reply instead of line-editing a weak artefact ("Please take a careful pass over this work, thoroughly checking it for accuracy and completeness yourself."). Authors are asked not to need the same feedback twice, and "If review comments are just being fed into an agent to update an artifact and then forgotten, this can be a net-negative use of scarce reviewer time."

Evidence of effect: none.

Transferable to us: add a short note on where the maintainer's expertise is needed, the risks and the alternatives, keep testing instructions in a separate labelled block, and record each maintainer correction so it is not needed again.

### 8. GOV.UK writing standards: plain English for specialists, a review checklist, change notes

Source: GOV.UK content and publishing guidance ("Use clear language", "Review standard content types", "Write change notes").

URL: https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/writing-guidelines/clear-language/ ; https://guidance.publishing.service.gov.uk/publish-update-retire-content/standard-content-types/review-standard/ ; https://guidance.publishing.service.gov.uk/writing-to-gov-uk-standards/writing-guidelines/change-notes/

Date: no date shown (the old gov.uk/guidance/content-design URL redirects here).

Mechanism: "Plain English is mandatory for all of GOV.UK." It applies to experts too: "Research shows that people with higher levels of literacy prefer plain English because it allows them to understand the information as quickly as possible." and "Some users can understand complex specialist language, but they do not want to read it if there’s an alternative." Limits are concrete: "Paragraphs should have no more than 5 sentences each. Try to split up sentences that are over 25 words long." Reviewers use a checklist (body text should "begin with what’s most important to users (not to government)") and send drafts back with reasons ("select ‘Reject’ and write an internal note explaining the reasons why"). Change notes must say what changed: "Do not say the page has been updated without saying what has changed.", with good examples ("‘Form A123 - question 4 on page 2 now asks for your previous address.’") and bad ones ("‘Guidance updated.’").

How it was kept usable: limits serve quality, not length: "There’s no maximum or minimum overall page length. It’s most important that you write well. If you write only a single paragraph but it’s full of jargon, then it’s too long." The words-to-avoid list "is not exhaustive. It’s an indicator to show you the sort of language that confuses users."

Evidence of effect: the guidance cites legal-language research (see source 13). These pages report no measurement of GOV.UK's own rules.

Transferable to us: write review replies and revision notes like GOV.UK change notes (what changed and where, most important first), and give the critic good/bad pairs instead of more abstract rules.

### 9. GOV.UK process: 2i, review as you go, pair writing

Source: Inside GOV.UK and GDS blogs.

URL: https://insidegovuk.blog.gov.uk/2017/02/06/talk-more-queue-less-faster-updates-for-gov-uk/ ; https://insidegovuk.blog.gov.uk/2016/03/21/improving-the-gov-uk-content-team/ ; https://gds.blog.gov.uk/2016/09/21/it-takes-2-how-we-use-pair-writing/

Date: 6 February 2017; 21 March 2016; 21 September 2016.

Mechanism: every item gets "2i" ("second pair of eyes") before publishing, because "when you spend time writing a piece of content it becomes harder to imagine yourself as a user reading it for the first time." (2017). Reviewers are trained: "an induction programme with a mentor to help someone develop, followed by a test and a probation period" (2016). In 2017 GDS moved review earlier: "We’ve changed the way we work so that we review as we go." A colleague discusses the plan, then the draft, and 2i is done by "someone who hasn’t been involved in the writing process". Pair writing starts by agreeing "the ‘user acceptance criteria’ for the piece of content", the content designer's job "is to challenge jargon", and "You’ll know you’ve finished when you’ve addressed all the user needs you wrote at the start of the session."

How it was kept usable: simple items may skip a step ("If you’re working on something simple, you can skip one of the chats"). Feedback is time-boxed, or "the polishing process can be never-ending". The 2i queue was watched through "the number of items in the queue, the age of the oldest item, and how many items are older than a week" (2016).

Dropped or changed: queue-only 2i, because "we ended up with far more people producing content than we had people trained to 2i it" (2017); pair-writing training for other departments ("this is no longer the case", pair-writing post).

Evidence of effect: self-reported, no numbers: "because the quality is now much higher, more content flies straight through 2i and is published first time round. When things do come back, amends are much smaller." Reported downsides: "It can also be daunting to receive a long page of written feedback", and "Explaining all the background to someone else can take much longer than just writing the content would".

Transferable to us: keep a final reviewer with no writing context, review the plan (what the maintainer must learn, stated as acceptance criteria) before drafting, cap the rounds, and keep feedback short.

### 10. Paraphrase and highlighter testing (US federal plain language; GDS)

Source: digital.gov Plain Language Guide Series (plainlanguage.gov now redirects here); GDS user research blog.

URL: https://digital.gov/guides/plain-language/test/paraphrase-testing ; https://digital.gov/guides/plain-language/test ; https://userresearch.blog.gov.uk/2014/09/02/a-simple-technique-for-evaluating-content/

Date: digital.gov no date shown; GDS post 2 September 2014.

Mechanism: "Paraphrase testing will tell you what a reader thinks a piece of writing means and will help you know if they’re interpreting the message as you intended." Method: "Each time the participant reaches the end of a section, ask them to tell you in their own words what that section means." Testers ask "What would you do if you read this page?" and avoid yes/no questions; the overview says "Plan to test at least twice." In the GDS highlighter test, readers "underline things that made them feel more confident about the service in green, and things that made them feel less confident in red."

How it was kept usable: 6 to 9 participants, and reserved for widely read texts ("it probably isn’t worth the time to test documents that go to a small number of people").

Evidence of effect: case reports from the Veterans Benefits Administration, without numbers. Asking about clarity misled: "they all said that it was clear. Yet several would have done something other than what VBA wanted because they had a different definition of “service-connected.”" A rewrite that gave an approximate date "eliminated countless phone calls".

Transferable to us: before posting, have a fresh-context model restate each section and say what it would do next as the maintainer; any mismatch with the intended message is a defect; never ask it "is this clear?".

### 11. US Army: bottom line up front and a four-item quick screen

Source: Department of the Army Pamphlet 600–67, "Effective Writing for Army Leaders".

URL: https://www.govinfo.gov/content/pkg/GOVPUB-D101-PURL-LPS69018/pdf/GOVPUB-D101-PURL-LPS69018.pdf

Date: 02 June 1986.

Mechanism: the office rules start with "Put the recommendation, conclusion, or reason for writing—the “bottom line”—in the first or second paragraph, not at the end." Writers "start with the information they would keep if they had to get rid of all the rest." The programme is cut to two demands: "These new writing guidelines mandate two critical changes that leaders must demand." (main idea first; active voice). Supervisors run a "quick–screen edit": in one reading they mark the bottom line, passive constructions, "Any unnecessary long words or jargon" and "Spelling, punctuation, or grammar mistakes", and the writer then must "Change only the other highlighted problems."

How it was kept usable: the screen is narrow by design: "It’s a screen because you highlight only those errors that are distracting."

Evidence of effect: none in the pamphlet.

Transferable to us: put a three- or four-item screen at the top of the critic prompt and have the reviser change only the flagged spans.

### 12. Google and Microsoft style guides: a short core over a long reference

Source: Google developer documentation style guide (Highlights, About, Philosophy); Microsoft Writing Style Guide (Top 10 tips).

URL: https://developers.google.com/style/highlights ; https://developers.google.com/style ; https://developers.google.com/style/philosophy ; https://learn.microsoft.com/en-us/style-guide/top-10-tips-style-voice

Date: Highlights and About updated 2026-10-09; Philosophy 2024-10-15; Microsoft page 2026-07-06.

Mechanism: Google: "The style guide covers a lot of material, so the following page provides an overview of its most important points." It sets precedence: project-specific style first, then the guide, then outside references. Microsoft's ten tips include "Lead with what's most important. Front-load keywords for scanning." and "Give customers just enough information to make decisions confidently. Prune every excess word."

How it was kept usable: rules may be broken: "This guide contains guidelines, not rules. Depart from it when doing so improves your content." Reasons stay out of the rules: "Too much explanation can clutter up a page. Readers most often want a brief answer to a specific question, rather than a detailed explanation." Google later added "occasional explanations in the What's new page".

Evidence of effect: none.

Transferable to us: keep a one-screen core of about ten rules that writer and critic always see, keep rationale in a reference consulted on demand, and let each project's own guide override house rules.

### 13. Measured: concise, objective text, and experts preferring plain language

Source: Morkes and Nielsen, "Concise, SCANNABLE, and Objective: How to Write for the Web" (NN/g); Loranger, "Plain Language Is for Everyone, Even Experts" (NN/g); Trudeau, "Achieving Clarity: Eight Data-Driven Tips for Legal Communication", Michigan Bar Journal.

URL: https://www.nngroup.com/articles/concise-scannable-and-objective-how-to-write-for-the-web/ ; https://www.nngroup.com/articles/plain-language-experts/ ; https://www.michbar.org/file/barjournal/article/documents/pdf4article2079.pdf

Date: NN/g study page dated 1 January 1997 (the text says the studies ran in summer 1997); experts article 8 October 2017; Trudeau September 2012.

Mechanism: rewrites compared against an original. "In this empirical study, 51 Web users tested 5 variations of a Web site." The concise version cut "Certain less-important information", "bringing the word count for each page to about half"; the objective version "presented information without exaggeration, subjective claims, or boasting."

How it was kept usable: not applicable (research).

Evidence of effect: measured. The site "scored 58% higher in measured usability when it was written concisely, 47% higher when the text was scannable, and 27% higher when it was written in an objective style instead of the promotional style", and all three together "resulted in 124% higher measured usability." Limits: 1997, a travel site, and programmers and writers were excluded. An engineer's survey comment from the same page fits our readers: "I want to hear fact, not platitudes and self-serving ideology." NN/g 2017 (qualitative, domain experts): "even highly educated online readers crave succinct information that is easy to scan, just like everyone else." Trudeau surveyed 376 people: "As the respondent’s education increased, so did the respondent’s preference for plain language", from "77% for respondents with less than a bachelor’s degree" to "86% for respondents with law degrees". That is preference, not comprehension.

Transferable to us: the change with measured benefit is cutting promotional and less-important material; writing for an expert maintainer means plain and short, not more explanation.

### 14. Measured: what makes a good bug report

Source: Bettenburg, Just, Schröter, Weiss, Premraj, Zimmermann, "What Makes a Good Bug Report?" (FSE 2008); Mozilla Bug Writing Guidelines; Simon Tatham, "How to Report Bugs Effectively".

URL: https://www.st.cs.uni-saarland.de/publications/details/bettenburg-tr-2008/ ; https://thomas-zimmermann.com/publications/files/bettenburg-fse-2008.pdf ; https://bugzilla.mozilla.org/page.cgi?id=bug-writing.html ; https://www.chiark.greenend.org.uk/~sgtatham/bugs.html

Date: technical report March 2008 (FSE 2008); Mozilla no date shown; Tatham © 1999.

Mechanism: a survey of Apache, Eclipse and Mozilla developers and reporters, plus a prototype checker, CUEZILLA, that "measures the quality of new bug reports; it also recommends which elements should be added to improve the quality." Mozilla's guidance says a summary "should explain the problem, not your suggested solution", "Steps to reproduce are the most important part of any bug report", and "Clearly separate facts (observations) from speculations." Tatham: "the aim of a bug report is to enable the programmer to see the program failing in front of them."

How it was kept usable: Mozilla pairs instructions with good and bad examples (Good: "Cancelling a File Copy dialog crashes File Manager"; Bad: "Software crashes").

Evidence of effect: measured needs, not an intervention. "The analysis of the 466 responses revealed an information mismatch between what developers need and what users supply." "Among the problems experienced by developers, incomplete information was, by far, most commonly encountered." One developer: "The biggest causes of delay are not wrong information, but absent information." Heavy setups get deferred: reports whose repro steps need "more than an hour or so (max) just to set up" must be "quite serious before they’ll get attention". The automatic checker was weak: it "was able to predict the quality of 31-48% of bug reports accurately". Tatham argues for length ("Be verbose. Give more information rather than less."), which matches the finding that missing facts hurt more than extra ones.

Transferable to us: treat a missing reproduction fact as blocking and length as secondary, keep facts and hypotheses in separate sentences, and don't expect an automatic quality score to replace a reader.

### 15. Measured: PR descriptions and review outcomes

Source: Pirouzkhah, Wurzel Gonçalves, Bacchelli, "The Value of Effective Pull Request Description" (arXiv); Ram, Sawant, Castelluccio, Bacchelli, "What Makes a Code Change Easier to Review" (ESEC/FSE 2018); Bacchelli and Bird, "Expectations, Outcomes, and Challenges of Modern Code Review" (ICSE 2013).

URL: https://arxiv.org/abs/2602.14611 (full text https://arxiv.org/html/2602.14611) ; https://zenodo.org/records/1420271/files/reviewability.pdf?download=1 ; https://www.microsoft.com/en-us/research/publication/expectations-outcomes-and-challenges-of-modern-code-review/

Date: submitted 16 February 2026; 2018; May 2013.

Mechanism: Pirouzkhah et al. derived eight recommended elements from 22 guideline sources (purpose, reason, code explanation, issue link, type of feedback needed, file review order, test explanation, screenshots), then related their presence to outcomes in 80K GitHub PRs from 156 projects and surveyed 64 developers.

How it was kept usable: not applicable (research).

Evidence of effect: associations, not experiments. "Most of the analyzed relationships showed negligible importance. However, PRs that include in their description an explanation of the code and request a specific type of feedback are more likely to be merged." Descriptive elements, including testing information, "are consistently perceived by developers as important for supporting comprehension". Descriptions "are also more common in mature projects and complex changes, suggesting they are written when most useful rather than as a formality." Ram et al. (10 interviews, 98 rated changes): "The change description is the most frequently brought up aspect that developers feel affect the reviewability." and "Nine out of the ten interviewees stressed that mentioning the motivation behind a specific change along with what is being changed is essential". Bacchelli and Bird: "code and change understanding is the key aspect of code reviewing".

Transferable to us: always give the motivation and a code-level explanation, end with the specific review wanted (for example "please check the locking in X"), and keep testing information in its own block.

## Part 2: shorter entries

### 16. Templates: mixed effects; sample documents instead

Source: Li, Yu, Wang, Lei, Wang, Wang, "To Follow or Not to Follow: Understanding Issue/Pull-Request Templates on GitHub", IEEE TSE 49(4) (author copy); PostgreSQL wiki "Submitting a Patch"; Slab's interview with Stripe's documentation manager (a secondhand account).

URL: https://whystar.github.io/res/paper/template-TSE2022.pdf ; https://wiki.postgresql.org/wiki/Submitting_a_Patch ; https://slab.com/blog/stripe-writing-culture/

Date: April 2023; wiki last edited 30 April 2024; Slab post 2 September 2020.

Mechanism: GitHub templates pre-fill every new issue or PR. PostgreSQL lists what a patch mail must contain but asks "kindly do not format your email like you're filling out a form", and wants an opening paragraph covering "This is the kind of problem I'm trying to solve This is what it is doing right now This is what it will do." Stripe uses model documents: "these sample documents are more useful than fill-in-the-blank templates".

How it was kept usable: Stripe checks content, not form ("Standardization at Stripe isn’t represented by a series of templates employees plop their knowledge into like Mad Libs."), and reserves editorial review for "high-leverage documents".

Evidence of effect: Li et al. (observational): after adoption, "the monthly volume of incoming issues and PRs decreases, and issues have fewer monthly discussion comments and longer resolution duration"; users rated templates useful but "reported challenges in using templates (e.g., excessive and irrelevant information request)". PostgreSQL and Stripe: none.

Transferable to us: replace section templates with two or three exemplary accepted commits or PRs per project, and check required facts as a checklist instead of as headings.

### 17. Instruction density: long rule lists lower compliance

Source: Jaroslawicz et al., "How Many Instructions Can LLMs Follow at Once?" (IFScale); Harada et al., "Curse of Instructions" (ICLR 2025 submission; the OpenReview page asked for a challenge, so this is a hosted copy).

URL: https://arxiv.org/abs/2507.11538 ; https://shivam.dev/papers/curse-of-instructions.pdf

Date: 15 July 2025; the copy carries no date beyond "Under review as a conference paper at ICLR 2025".

Mechanism: benchmarks that put many verifiable instructions into one prompt and count how many are followed.

How it was kept usable: not applicable (research).

Evidence of effect: "even the best frontier models only achieve 68% accuracy at the max density of 500 instructions", with "bias towards earlier instructions" (keyword-inclusion tasks, not style rules). "the success rate of all the instructions is precisely explained by the success rate of individual instructions to the power of total number of instructions"; self-refinement raised ten-instruction success "by GPT-4o from 15% to 31% and Claude 3.5 Sonnet from 44% to 58%", and "precision is more important than recall in feedback".

Transferable to us: keep the writer's resident rules few and front-loaded, move checkable rules into the checker, and give the reviser exact, span-level findings.

### 18. Xen and Qubes OS: the target projects' own rules

Source: Xen Project "Sending patches"; Qubes OS developer documentation, "Coding style".

URL: https://xenbits.xen.org/docs/unstable/process/sending-patches.html ; https://doc.qubes-os.org/en/latest/developer/code/coding-style.html

Date: no dates shown.

Mechanism: Xen: "A good commit message will describe the current situation, the desired goal, and the way this goal is being achieved." Extra material goes after `---`, including "potential enhancements, other possible solutions, etc., which should not be part of the commit message." Qubes adopts Chris Beams' seven rules, including "Use the body to explain what and why rather than how."

How it was kept usable: both lists are short, and Xen allows trimming: "Parts of that can be omitted in obvious cases."

Evidence of effect: none.

Transferable to us: check these project rules before house rules (the precedence Google's guide uses).

### 19. Git SubmittingPatches

Source: Git project, "SubmittingPatches".

URL: https://git-scm.com/docs/SubmittingPatches

Date: last updated in Git 2.56.0.

Mechanism: the body "explains the problem the change tries to solve", "justifies the way the change solves the problem", lists "alternate solutions considered but discarded, if any", and "records the resolution of design or viability concerns raised by the community during the review". "Try to make sure your explanation can be understood without external resources."

How it was kept usable: conventions save words ("You do not have to say "Currently"", since the problem statement describes the code without the change), and reviewers check the message: "The reviewers will also make sure that your proposed log message will serve this purpose well."

Evidence of effect: none.

Transferable to us: after review, fold resolved design questions into the commit message rather than a revision diary.

### 20. OpenStack

Source: OpenStack Contributor Guide, "Git".

URL: https://docs.openstack.org/contributors/common/git.html

Date: no date shown.

Mechanism: "Commit messsages are the first things a reviewer sees" [sic]. "The body should contain all the important information related to the problem, without assuming that the reader understands the source of the problem or has access to external sites."

How it was kept usable: a fixed layout (summary line, body, footers); "The character limit is 50 characters." for the summary.

Evidence of effect: none. The older wiki page (https://wiki.openstack.org/wiki/GitCommitMessages) refused connections directly and through a proxy, and the Wayback Machine returned 429, so it is not quoted.

Transferable to us: put the key log lines in the text itself rather than only behind a link.

### 21. Diátaxis, adopted by Canonical

Source: Diátaxis framework site; Canonical's adoption post by Daniele Procida.

URL: https://diataxis.fr/ ; https://diataxis.fr/compass/ ; https://diataxis.fr/how-to-use-diataxis/ ; https://ubuntu.com/blog/diataxis-a-new-foundation-for-canonical-documentation

Date: diataxis.fr no date shown; Canonical post 15 December 2021.

Mechanism: four forms of documentation that stay apart: "Each has its own purpose, each requires its own distinct form and style – and each should be kept distinct from the others." A how-to "can assume that the reader has already acquired competence and familiarity with the machinery" (both Canonical post). The compass asks two questions ("action or cognition? acquisition or application?") and can be applied "at the level of sentences and words".

How it was kept usable: small steps instead of a restructuring plan: "What user need is represented by this? How well does it serve that need? What can be added, moved, removed or changed to serve that need better?", then "What single next action will produce an immediate improvement here?"

Evidence of effect: testimonials only (Gatsby, Cloudflare, Vonage on diataxis.fr).

Transferable to us: classify each paragraph of a PR body as description, test narrative or background, and move what doesn't belong in the description.

### 22. Kubernetes SIG Docs review checklist

Source: Kubernetes SIG Docs, "Reviewing pull requests".

URL: https://kubernetes.io/docs/contribute/review/reviewing-prs/

Date: last modified 7 November 2026.

Mechanism: checks are questions ("Are there long sentences which could be shorter or less complex?"; "Are there any complicated or archaic words which could be replaced with a simpler word?").

How it was kept usable: review is scoped to the change: "Focus on the language and grammar of the parts of the page that the author is changing." Moved content is not nitpicked.

Evidence of effect: none.

Transferable to us: phrase critic checks as questions, asked only about text the draft changed or added.

### 23. 18F content guide

Source: 18F Content Guide (now at guides.18f.org).

URL: https://guides.18f.org/content-guide/our-approach/gather-feedback/ ; https://guides.18f.org/content-guide/

Date: no dates shown.

Mechanism: structure before wording: "Though you may be tempted to give line edits on an early draft, resist this temptation!" and "Focus on the central goal or message of the piece—not specific wording or stylistic decisions." Reader questions include "Does it assume knowledge that the reader might not have?" and "What do we want readers to do next?"

How it was kept usable: the guide invites pruning: "If a certain section isn’t relevant to you and your team, delete it."

Evidence of effect: none.

Transferable to us: run the critic in two passes, message and structure first, wording only after.

### 24. Mailchimp content style guide

Source: Mailchimp Content Style Guide.

URL: https://styleguide.mailchimp.com/ ; https://styleguide.mailchimp.com/voice-and-tone/

Date: no dates shown.

Mechanism: "You have the same voice all the time, but your tone changes." "We want to educate people without patronizing or confusing them."

How it was kept usable: rules bend ("We break a number of grammar rules for clarity, practicality, or preference."), and the guide is split by content type so writers look up only their part.

Evidence of effect: none.

Transferable to us: one voice, with tone set per artefact (advisory, review reply, list mail).

### 25. Amazon six-page narratives

Source: Jeff Bezos, 2017 Letter to Shareholders.

URL: https://www.aboutamazon.com/news/company-news/2017-letter-to-shareholders

Date: published 18 April 2018.

Mechanism: six-page memos are read silently at the start of meetings. "The great memos are written and re-written, shared with colleagues who are asked to improve the work, set aside for a couple of days, and then edited again with a fresh mind."

How it was kept usable: no checklist ("It would be extremely hard to write down the detailed requirements that make up a great memo."); instead "you can improve results through the simple act of teaching scope".

Evidence of effect: the CEO's account only.

Transferable to us: a fresh-context editing pass stands in for "set aside" without adding delay.

### 26. GitLab handbook

Source: GitLab Handbook, "Communication".

URL: https://handbook.gitlab.com/handbook/communication/

Date: last modified 30 October 2026.

Mechanism: "When cross-linking issues or MRs, include a preview of the content you are linking", e.g. "this would cause performance issue similar to #123456" instead of "this would cause issue similar to #123456". "If you have multiple points in a comment or email, please number them."

How it was kept usable: rules come with a good and an avoid example.

Evidence of effect: none.

Transferable to us: when citing an issue or commit, say in a few words what it shows.

### 27. 37signals (Basecamp)

Source: 37signals, "The 37signals Guide to Internal Communication".

URL: https://basecamp.com/guides/how-we-communicate

Date: no date shown.

Mechanism: "If your words can be perceived in different ways, they’ll be understood in the way which does the most harm." "Occasionally pick random words, sentences, or paragraphs and hit delete. Did it matter?"

How it was kept usable: the principles "aren’t requirements".

Evidence of effect: none.

Transferable to us: a deletion test in the critic (drop each sentence; keep it only if the maintainer would lose something).

### 28. Python PEPs, Rust RFCs, Oxide RFDs

Source: PEP 1 (Python); Rust RFC process README; Oxide RFD 1.

URL: https://peps.python.org/pep-0001/ ; https://raw.githubusercontent.com/rust-lang/rfcs/master/README.md ; https://rfd.shared.oxide.computer/rfd/0001

Date: PEP 1 last modified 2026-11-08; others no date shown.

Mechanism: PEP editors check that a PEP is "sound and complete" and that its language is "correct and conformant"; a Rejected Ideas section records reasons, "preventing people from bringing up the same rejected idea again". Rust: RFCs that "do not present convincing motivation, demonstrate lack of understanding of the design's impact, or are disingenuous about the drawbacks or alternatives tend to be poorly-received." Oxide RFD 1 quotes RFC 3: "Notes are encouraged to be timely rather than polished."

How it was kept usable: one idea per document: "the more focused the PEP, the more successful it tends to be", and editors may reject PEPs that "appear too unfocused or too broad".

Evidence of effect: none.

Transferable to us: one line on the alternative we rejected, and why, answers the maintainer's first question before it is asked.

### 29. Other prose linters in use

Source: repository and docs pages of Grafana, Elastic, Canonical, Datadog, Spectro Cloud, the Vale ports of the Google and Microsoft guides, write-good, alex and textlint.

URL: listed per tool below.

Date: Grafana page last reviewed 28 May 2024; the others show no date.

Mechanism: Grafana (https://grafana.com/docs/writers-toolkit/review/lint-prose/) lists four repositories that run Vale in CI and allows an opt-out: "To skip Vale linting in CI, include <-- vale = NO --> in your pull request description." Elastic (https://raw.githubusercontent.com/elastic/vale-rules/main/README.md ; https://raw.githubusercontent.com/elastic/docs-actions/main/vale/lint/README.md) "lints changed Markdown, MDX, YAML, and YML files in PR", its `fail_on_error` input defaults to `false`, repositories can override severities in `.vale-overrides.ini`, and spelling is an opt-in "experimental" rule. Canonical (https://raw.githubusercontent.com/canonical/praecepta/main/README.md): "no additions will be considered unless they are part of the Canonical Style Guide", rule tests "run in CI", and alerts arrive as PR review comments through reviewdog. Datadog (https://raw.githubusercontent.com/DataDog/datadog-vale/main/README.md): each rule carries a `link` to the guideline it enforces. Spectro Cloud (https://raw.githubusercontent.com/spectrocloud/librarium/master/docs/contributing/checks-and-ci.md): `make check-writing` before a PR, plus a weekly whole-repository spelling job that "The Documentation & Education team monitors". The Vale ports of the Google and Microsoft guides (https://raw.githubusercontent.com/errata-ai/Google/master/README.md) are "neither maintained nor endorsed by Google" and ship per-rule fixtures with expected output. write-good (https://raw.githubusercontent.com/btford/write-good/master/README.md): "Do not use this tool to be a jerk to other people about their writing." alex (https://raw.githubusercontent.com/get-alex/alex/main/readme.md): "Sometimes alex makes mistakes", handled with inline ignore comments. textlint (https://raw.githubusercontent.com/textlint/textlint/master/README.md): "No bundled rules."

How it was kept usable: opt-outs (Grafana's PR marker, alex's inline ignores), non-blocking defaults (Elastic), per-repository severity overrides, a scope rule for new rules (Canonical), and a link plus fixtures for every rule.

Evidence of effect: none of these publish effect data.

Transferable to us: give each regex rule a link to the guide line it enforces and a documented way to suppress it with a reason.

### 30. Other studies

Source: Tian, Zhang, Stol, Jiang, Liu, "What Makes a Good Commit Message?" (ICSE 2022); Xiao et al., "Generative AI for Pull Request Descriptions"; Watanabe et al., "How AI Coding Agents Communicate".

URL: https://arxiv.org/abs/2202.02974 ; https://arxiv.org/abs/2402.08967 ; https://arxiv.org/abs/2602.17084

Date: 7 February 2022; 14 February 2024; 19 February 2026.

Mechanism: repository studies (Tian et al. also test whether good messages can be identified automatically).

How it was kept usable: not applicable (research).

Evidence of effect: Tian et al., in almost 1,600 messages from five projects, "an average of circa 44% of messages could be improved", and "there is surprisingly little guidance available for writing good commit messages". Xiao et al. (https://arxiv.org/abs/2402.08967, 14 February 2024), 18,256 PRs: "PRs enhanced by Copilot for PRs require less review time and have a higher likelihood of being merged", and developers "often complement the automated descriptions with their manual input" (association only). Watanabe et al. (https://arxiv.org/abs/2602.17084, 19 February 2026): AI coding agents "exhibit distinct PR description styles, which are associated with differences in reviewer engagement, response time, and merge outcomes."

Transferable to us: description style measurably changes how reviewers respond, but these are associations; treat them as reasons to test our formats, not as proof of a format.

## Part 3: what lasted, what was dropped, and how rules stayed usable

What was dropped or changed:

- GOV.UK replaced queue-only 2i with review as you go (2017) when trained reviewers became the bottleneck, and stopped running pair-writing training for other departments.
- proselint stopped tracking its precision score once it had no open corpus.
- Stripe chose sample documents over fill-in templates; GitHub template users complained about "excessive and irrelevant information request".
- Google moved from generally not explaining its rules ("We generally don't explain the reasoning behind most of our guidelines") to occasional explanations in its What's new page.
- Readability scores stayed advisory wherever they appear (GitLab suggestion level; Vale's warning about padding prose to move a number).

How rules were kept usable:

- A short core over the full guide: Google Highlights, Microsoft Top 10, the Army's "two critical changes" and its four-item screen.
- Only near-certain checks block; subjective checks are warnings or suggestions; new rules start as warnings (GitLab, Red Hat, Vale).
- Only changed text is checked (Red Hat `diff_context`, Elastic changed lines, Kubernetes "the parts of the page that the author is changing").
- Every rule has tests and a link to the guidance it enforces (Red Hat fixtures, Canonical CI tests, Datadog `link`).
- Explicit permission to deviate (Google "guidelines, not rules", checkpatch "Your judgement takes precedence", 18F "delete it").
- Paired good and bad examples instead of abstract rules (kernel tip tree, GOV.UK change notes, Mozilla, Google CL descriptions).
- A second reader who did not write the text, trained, with a tracked queue (GOV.UK 2i).

## Part 4: the eight mechanisms most transferable to our pipeline

1. Split the rule list by checkability. Rules that name words or patterns go to the regex checker; rules that need a reader go to the critic, which receives the checker's findings. A critic comment that keeps recurring becomes a tested regex rule; a regex rule that is overridden more often than followed is demoted. Source: https://docs.vale.sh/guides/ai-review
2. Severity tiers with a noise budget. FAIL only for near-certain checks; new rules start as WARN and are promoted after a clean run over past texts; length and readability numbers stay informational. Source: https://docs.gitlab.com/development/documentation/testing/vale/
3. Calibrate every rule on accepted texts, precision first. A rule stays only if it is silent on a corpus of maintainer-accepted Qubes, Xen and Linux commits and PRs and fires on drafts that maintainers criticised; track each rule's false alarms. Sources: https://docs.vale.sh/guides/agents.md ; https://raw.githubusercontent.com/amperser/proselint/main/docs/philosophy.md
4. A short core and a quick screen. Keep three or four must-haves always in view (bottom line first, who did what, no jargon, facts apart from hypotheses) and move the long rationale out of the resident prompt, since compliance falls as instruction count rises. Sources: https://www.govinfo.gov/content/pkg/GOVPUB-D101-PURL-LPS69018/pdf/GOVPUB-D101-PURL-LPS69018.pdf ; https://arxiv.org/abs/2507.11538
5. Problem, impact, fix; transient material below the cut. Problem and user impact first, then context, problem and solution in separate paragraphs for a "competent reader"; test logs, version history and notes for the maintainer go below `---` or into a labelled test block. Sources: https://docs.kernel.org/process/submitting-patches.html ; https://xenbits.xen.org/docs/unstable/process/sending-patches.html ; https://chromium.googlesource.com/chromium/src/+/HEAD/docs/contributing.md
6. Write the top last and re-check it against the final diff. Generate the body, then one impact paragraph, one sentence and the title; before each push, confirm the description still matches the change. Sources: https://docs.kernel.org/admin-guide/reporting-issues.html ; https://google.github.io/eng-practices/review/developer/cl-descriptions.html
7. A paraphrase test by a reader that did not write the text. A fresh-context model restates each section and says what it would do next as the maintainer; every mismatch with the intended message is a defect. Sources: https://digital.gov/guides/plain-language/test/paraphrase-testing ; https://insidegovuk.blog.gov.uk/2017/02/06/talk-more-queue-less-faster-updates-for-gov-uk/
8. Say what review you need. End with the specific feedback wanted and where the maintainer's expertise matters; in 80K PRs, requesting a specific type of feedback was the element most consistently associated with favourable outcomes, including merging. Sources: https://arxiv.org/abs/2602.14611 ; https://chromium.googlesource.com/chromium/src/+/HEAD/docs/accountability.md

## Pages that could not be fetched

- OpenStack wiki GitCommitMessages: connection refused (direct and through a proxy); Wayback Machine 429. Used docs.openstack.org instead.
- Readability Guidelines (readabilityguidelines.co.uk): bot-verification page. Not used.
- IEEE Xplore and ACM Digital Library pages for the template and bug-report papers: 202/403. Used the authors' copies.
- SSRN abstract for Trudeau's study: 403. Used his Michigan Bar Journal article.
- OpenReview page for "Curse of Instructions": challenge page. Used a hosted copy of the submission.
- armypubs.army.mil copy of AR 25-50: returned an HTML block page; the home.army.mil copy failed TLS verification. Used DA PAM 600-67 on govinfo.gov.
- sback.it copy of Ram et al.: 202. Used the Zenodo record.
