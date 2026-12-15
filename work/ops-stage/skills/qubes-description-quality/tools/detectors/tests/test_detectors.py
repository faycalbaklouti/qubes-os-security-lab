import pytest

import detectors
from detectors.prose import clean


def checks_of(warnings, check):
    return [w for w in warnings if w.check == check]


def assert_flags(detector, text, sub=None, quote=None, kind="markdown"):
    found = detector(text, kind)
    assert found, f"{detector.__name__} missed: {text!r}"
    for w in found:
        assert text[w.start:w.end] == w.quote
    if sub is not None:
        assert any(w.sub == sub or w.sub.startswith(sub) for w in found), [w.sub for w in found]
    if quote is not None:
        assert any(quote in w.quote for w in found), [w.quote for w in found]
    return found


def assert_clean(detector, text, kind="markdown"):
    found = detector(text, kind)
    assert not found, f"{detector.__name__} flagged a clean sentence: {[(w.sub, w.quote) for w in found]}"


MAINTAINER_CLEAN = [
    "We don't need Travis CI anymore.",
    "The 'file' salt module is broken in Fedora 37.",
    "I think this is the key information.",
    "But qrexec assumes it's uint32_t.",
    "There is no stdout_fd argument to this function.",
    "Yes, that sounds better.",
    "Everything they do can be done better in qubesd.",
    "This has the problem that get_user_pages() does not work in some cases.",
]


@pytest.mark.parametrize("sentence", MAINTAINER_CLEAN)
@pytest.mark.parametrize("detector", [d for d in detectors.PROSE_DETECTORS if d is not detectors.agentless_passive])
def test_clean_maintainer_sentences_raise_no_warning(detector, sentence):
    assert_clean(detector, sentence)


def test_identifier_density():
    assert_flags(detectors.identifier_density,
                 "Pass `\"$1\"` to `setup_volatile_secret_key_dir` in `arch-chroot-lite`, fail closed if `$1` is empty.",
                 sub="code_dense")
    assert_clean(detectors.identifier_density, "There is `qvm.devices` state for this, see docstring for example.")


def test_semicolon_and_dash_chains():
    assert_flags(detectors.dash_semicolon_chains,
                 "In a container it woke up 0 times in 2.5 s, in each of 3 runs; the previous version woke up 4 times.",
                 sub="semicolon", quote=";")
    assert_flags(detectors.dash_semicolon_chains, "Withdrawn \u2014 unrelated to the audit.", sub="em_dash")
    assert_clean(detectors.dash_semicolon_chains,
                 "Collecting user choices could be moved earlier - it isn't trivial, but should be possible.")


def test_stacked_parentheticals():
    assert_flags(detectors.stacked_parentheticals,
                 "Protocol 1.9 allows images up to the limit (64 MiB, 32 MiB default), while the buffer still capped "
                 "them at 10000000 bytes (about 9.54 MiB).",
                 sub="two_parentheticals")
    assert_clean(detectors.stacked_parentheticals,
                 "If a config space read fails (reported to happen for some Thunderbolt devices), reads return 0xff.")
    assert_clean(detectors.stacked_parentheticals,
                 "But bad was not used to determine the return value of process_dirent() or read_dir().")


def test_long_sentences():
    assert_flags(detectors.long_sentences,
                 "Tested on Qubes OS 4.3.2 with qubes-core-dom0 4.3.53, a Fedora 44 builder qube and a disposable "
                 "template, with rootless podman 4.9.3 for the container executor, and with pytest, black and mypy, "
                 "which reported no new messages on the branch or on main.",
                 sub="long")


def test_possessive_chains():
    assert_flags(detectors.possessive_chains,
                 "The handler sends the target back as the failing file's name, while the client prints that name as "
                 "the link's location.",
                 sub="chain")
    assert_flags(detectors.possessive_chains, "Run `prepare-chroot-base`'s verification steps.", sub="identifier")
    assert_clean(detectors.possessive_chains, "From @marmarek's suggestion, we get vms from menu directories.")


def test_self_reference():
    assert_flags(detectors.self_reference, "This change removes the thread from the list before its message is shown.",
                 quote="This change")
    assert_flags(detectors.self_reference, "The fix sets the variable when starting the service.", quote="The fix")
    assert_clean(detectors.self_reference, "The fix in 5c074a7dc96d doesn't work.")


def test_framing_opener():
    assert_flags(detectors.framing_opener,
                 "On Qubes OS 4.3, pressing Ctrl+Alt+L in dom0 opens the logout dialog instead of locking the screen.",
                 quote="On Qubes OS 4.3,")
    assert_clean(detectors.framing_opener, "If no port can be allocated, allocate_vchan_port() should return 0.")
    assert_clean(detectors.framing_opener, "Pressing Ctrl+Alt+L in dom0 opens the logout dialog on Qubes OS 4.3.")


def test_phatic_formulas():
    assert_flags(detectors.phatic_formulas,
                 "The branch is rebased. Feel free to close anything in the queue that isn't worth review time.",
                 sub="closer")
    assert_flags(detectors.phatic_formulas, "Thanks for the review! The check now runs first.", sub="opener")


def test_discourse_markers():
    assert_flags(detectors.discourse_markers, "Separately, the template fails to build without the flag.",
                 sub="formal:separately")
    assert_flags(detectors.discourse_markers, "Furthermore, qubesdb keys are limited to 63 bytes.",
                 sub="formal:furthermore")
    assert_clean(detectors.discourse_markers, "But in the end rejected because of various limitations.")
    assert_clean(detectors.discourse_markers, "In addition to validating the command, check its syntax.")


def test_intensifiers():
    assert_flags(detectors.intensifiers, "The fix is robust and comprehensive.", sub="puffery:robust")
    assert_flags(detectors.intensifiers, "The traces show the verbatim console output.", sub="puffery:verbatim")
    assert_clean(detectors.intensifiers, "This is especially important for Arch's pacman, which uses GPGME.")


def test_hedges():
    assert_flags(detectors.hedges, "This might potentially break the updater.", sub="stack")
    assert_flags(detectors.hedges, "It appears that the workstation starts more services on boot.",
                 sub="impersonal:it appears that")
    assert_clean(detectors.hedges, "I think this is accidental?")
    assert_clean(detectors.hedges, "I've just tried and it seems to work well.")


def test_clefts_existentials():
    assert_flags(detectors.clefts_existentials, "What it loses are the restrictions the user configured for it.",
                 sub="wh_cleft")
    assert_flags(detectors.clefts_existentials, "It is the timer that fails.", sub="it_cleft")
    assert_flags(detectors.clefts_existentials, "There is a check that drops the packet.", sub="existential_rel")


def test_light_verbs():
    assert_flags(detectors.light_verbs, "The dummyqbs driver makes use of the GPU render engine itself.",
                 sub="lvc:make+use")
    assert_flags(detectors.light_verbs, "qubesd is responsible for handling the request.",
                 sub="periphrasis:responsible for")
    assert_clean(detectors.light_verbs, "XDG_CURRENT_DESKTOP set by the session takes precedence over DE=generic.")


def test_nominalization():
    assert_flags(detectors.nominalization_density, "Policy file modification wasn't done under lock.",
                 sub="subject_of_light_predicate")
    assert_clean(detectors.nominalization_density, "A required assignment can also take a device from another qube.")


def test_unclear_anaphora():
    text = ("The locks were never released, so every later domctl that takes the lock was retried forever. "
            "This happens when the domid space is used up.")
    assert_flags(detectors.unclear_anaphora, text, sub="pron_subject:unclear", quote="This")
    assert_clean(detectors.unclear_anaphora, "This looks like a power/clock management problem.")


def test_vague_quantifiers():
    assert_flags(detectors.vague_quantifiers, "The struct is shared by multiple threads simultaneously.",
                 sub="q:multiple")
    assert_clean(detectors.vague_quantifiers, "Some are quite unusual, but I think it's okay to include.")


def test_agentless_passive():
    assert_flags(detectors.agentless_passive, "Packages that do not have sorted tags will be rejected.",
                 sub="agentless")
    assert_clean(detectors.agentless_passive, "The rule was removed by qubesd.")
    assert_clean(detectors.agentless_passive, "The option is not supported.")


def test_noun_stacks():
    assert_flags(detectors.noun_stacks,
                 "Other users will also fail in case of grant table entries shortage.", sub="common4+")
    assert_clean(detectors.noun_stacks, "This looks like a power/clock management problem.")


def test_heavy_subjects():
    assert_flags(detectors.heavy_subjects,
                 "Two running qubes with the same manually set IP on different NetVMs stay allowed.",
                 sub="heavy_subject")


@pytest.mark.parametrize("subject,mood", [
    ("Fixed Default Kernel not being restored to a sane value", "past"),
    ("Typo fix in setup-ip script", "noun_phrase"),
    ("Fixing the updater", "gerund"),
    ("Adds a timeout to the updater", "third_person"),
])
def test_commit_subject_flags_non_imperative(subject, mood):
    found = detectors.commit_subject(subject)
    assert [w.sub for w in found] == [mood]


@pytest.mark.parametrize("subject", [
    "grub: always load both part_gpt and part_msdos",
    "dispvm: don't copy created-by-* tags from template",
    "qmemman: rate-limit surplus-only memory rebalances",
    "Fix crash in qrexec-daemon when the policy is missing",
    "version 4.3.12",
])
def test_commit_subject_accepts_imperative_and_formulaic(subject):
    assert detectors.commit_subject(subject) == []


def test_prose_cleaner_keeps_offsets_and_drops_non_prose():
    raw = ("Fixes QubesOS/qubes-issues#1234\n\nThe `qvm-run` call fails when the qube is paused.\n\n"
           "```\n$ qvm-run work true\n```\n<details><summary>Trace</summary>\nlog\n</details>\n\n"
           "> quoted reviewer text\n| a | b |\n\nWritten with AI assistance.\n")
    p = clean(raw)
    assert p.text == "The CODE call fails when the qube is paused."
    i = p.text.index("paused")
    a, b = p.orig_span(i, i + len("paused"))
    assert raw[a:b] == "paused"
    assert p.flags["disclosure"] == 1 and p.flags["details"] == 1 and p.flags["trailer_lines"] == 1


def test_commit_body_lines_are_joined():
    p = clean("Fix a crash in the\nupdater when the template is\nmissing.\n\nSigned-off-by: X <x@y>\n", kind="commit")
    assert p.text == "Fix a crash in the updater when the template is missing."


def test_detect_all_is_sorted_and_handles_empty_text():
    assert detectors.detect_all("") == []
    found = detectors.detect_all("Separately, the fix is robust; it works.\n\nThis change adds a check.",
                                 text_type="pr_description")
    assert found == sorted(found, key=lambda w: (w.start, w.code))
    assert {w.check for w in found} >= {"discourse_marker", "intensifier", "dash_semicolon", "self_reference"}
    assert all(w.level in ("high", "low") for w in found)
