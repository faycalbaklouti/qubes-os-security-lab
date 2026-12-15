NOMINAL_SUFFIX_RX = r"(?:tions?|sions?|ments?|ness(?:es)?|ities|ity|ances?|ences?|izations?|isations?)$"

NOMINAL_STOPLIST = frozenset("""
function section option version question position partition application documentation environment argument
comment document element instance reference interface difference sentence experience evidence license
licence distance audience entity identity utility facility city quality quantity authority priority
majority minority community security integrity capability compatibility entity activity property
mention attention intention notion fiction motion portion proportion station nation ration
emotion condition tradition addition edition definition description subscription prescription
moment comment segment fragment payment department apartment component statement settlement
government parliament agreement equipment instrument sentiment treatment
business witness harness wilderness
balance instance substance distance appearance sequence presence absence silence science
conscience defence defense license offence offense essence fence hence pence since
dependency agency frequency latency consistency
vulnerability assignment assignments configuration configurations implementation implementations
installation installations distribution distributions extension extensions notification notifications
permission permissions revision revisions session sessions transaction transactions exception exceptions
expression expressions selection collection collections partitions
""".split())

LIGHT_VERBS = frozenset({"make", "take", "give", "have", "do", "perform", "provide", "carry", "conduct", "offer"})

EVENT_NOUNS = frozenset("""
change check decision attempt use call look try guess assumption fix update test comparison mistake effort
suggestion request review note mention distinction choice improvement adjustment modification correction
cleanup rewrite pass analysis investigation evaluation validation verification assessment examination
inspection measurement observation recommendation contribution implementation introduction removal addition
conversion transition migration refactor rework run step action move switch restart reboot shutdown lookup
search query estimate impact effect influence overview summary explanation description answer reply response
proposal plan commitment support protection handling processing cleanup copy backup restore comparison
""".split())

LIGHT_VERB_IDIOMS = frozenset({
    ("make", "sense"), ("make", "sure"), ("take", "care"), ("take", "place"), ("take", "time"), ("take", "effect"),
    ("have", "time"), ("have", "access"), ("have", "chance"), ("have", "idea"), ("have", "problem"), ("have", "issue"),
    ("give", "up"), ("do", "nothing"), ("do", "anything"), ("do", "something"), ("do", "it"), ("do", "that"),
    ("do", "this"), ("do", "same"), ("do", "so"), ("take", "advantage"), ("have", "effect"), ("have", "impact"),
    ("provide", "information"), ("provide", "log"), ("provide", "output"), ("take", "precedence"),
    ("take", "priority"), ("have", "permission"), ("have", "regression"), ("have", "bug"),
})

PERIPHRASES = {
    "responsible for": "names the action itself: `is responsible for handling X` -> `handles X`",
    "in order to": "`to`",
    "make use of": "`use`",
    "has the ability to": "`can`",
    "have the ability to": "`can`",
    "is capable of": "`can`",
    "are capable of": "`can`",
    "due to the fact that": "`because`",
    "in the event that": "`if`",
    "for the purpose of": "`to` or `for`",
    "with regard to": "`about` or `for`",
    "with respect to": "`about` or `for`",
    "in terms of": "a direct object or `for`",
    "at this point in time": "`now`",
    "it is worth noting that": "delete; state the fact",
    "it should be noted that": "delete; state the fact",
    "it is important to note that": "delete; state the fact",
    "take into account": "`consider` or `count`",
    "take into consideration": "`consider`",
    "give rise to": "`cause`",
    "serves as": "`is`",
    "serve as": "`be`",
    "acts as": "`is`",
    "a number of": "the number, or `some`",
}

MODALS = ("can", "could", "may", "might", "must", "shall", "should", "will", "would")

HEDGE_ADVERBS = frozenset("""
probably possibly potentially perhaps maybe likely unlikely apparently presumably arguably seemingly conceivably
supposedly theoretically
""".split())
APPROXIMATORS = frozenset("""
roughly approximately somewhat fairly relatively rather mostly largely mainly generally typically usually normally
essentially basically
""".split())
HEDGE_VERBS = frozenset({"seem", "appear", "suggest", "indicate", "tend", "assume", "guess", "suspect", "suppose", "believe", "think", "wonder"})
HEDGE_ADJECTIVES = frozenset({"possible", "likely", "unlikely", "probable", "potential", "plausible", "conceivable", "uncertain"})
FIRST_PERSON_STANCE_RX = (
    r"\b(?:i|we) (?:think|believe|guess|suspect|suppose|assume|feel|wonder)\b|\bi'?m not (?:sure|certain)\b|\bnot sure\b"
    r"|\bi (?:don'?t|do not) think\b|\bi'?d say\b|\bafaik\b|\bafaict\b|\bafaiu\b|\biiuc\b|\biirc\b|\bimo\b|\bimho\b"
    r"|\bas far as i (?:know|can tell|understand|remember|see)\b|\bif i (?:understand|remember|recall) correctly\b"
)
IMPERSONAL_STANCE_RX = r"\bit (?:seems|appears|looks) (?:that|like|to)\b|\bit is (?:possible|likely|unlikely|probable) that\b|\bthere (?:may|might|could) be\b"

INTENSIFIERS_PLAIN = frozenset({"very", "really", "quite", "just", "actually", "so", "too", "pretty", "super"})
INTENSIFIERS_FORMAL = frozenset("""
extremely highly fully completely entirely totally absolutely truly deeply strongly significantly substantially
considerably greatly hugely vastly massively particularly especially clearly obviously definitely certainly surely
undoubtedly literally indeed exactly precisely perfectly incredibly seriously critically crucially fundamentally
inherently explicitly strictly purely merely silently reliably deterministically consistently correctly properly
""".split())
EVALUATIVE_PUFFERY = frozenset("""
robust comprehensive seamless crucial critical pivotal holistic actionable surgical concrete meaningful genuine
legitimate deterministic minimal significant substantial key essential vital paramount intricate nuanced meticulous
verbatim real-world
""".split())
EVALUATIVE_PLAIN = frozenset("""
good bad nice fine ok okay great better best wrong weird strange odd ugly nasty sane reasonable sensible simple
trivial easy hard tricky useful helpful annoying confusing
""".split())

AI_VOCABULARY = frozenset("""
delve leverage utilize utilise underscore showcase foster facilitate enhance bolster streamline robust comprehensive
crucial pivotal seamless seamlessly holistic actionable surgical ensure notably meticulous intricate landscape realm
tapestry harness empower elevate paramount nuanced garner commendable noteworthy invaluable align adhere encompass
multifaceted cornerstone testament boast effortlessly
""".split())

DISCOURSE_FORMAL = (
    "additionally", "furthermore", "moreover", "in addition", "notably", "importantly", "crucially", "specifically",
    "in particular", "overall", "in summary", "to summarize", "in short", "ultimately", "consequently", "therefore",
    "thus", "hence", "as a result", "accordingly", "however", "nevertheless", "nonetheless", "that said",
    "with that said", "conversely", "meanwhile", "alternatively", "indeed", "finally", "firstly", "secondly",
    "lastly", "note that", "instead", "otherwise", "similarly", "likewise", "separately", "independently", "besides",
    "in practice", "in this case", "in other words", "for example", "for instance", "to be clear", "to clarify",
    "in fact", "of course", "as such", "regardless", "importantly", "critically",
)
DISCOURSE_PLAIN = (
    "but", "so", "and", "or", "also", "then", "now", "still", "yet", "anyway", "anyways", "btw", "by the way", "otoh",
    "iow", "ah", "oh", "well", "ok", "okay", "hmm", "actually", "basically", "right", "fwiw", "plus", "first", "second",
    "and yes", "and no",
)
DISCOURSE_TO_FLAG = frozenset({
    "additionally", "furthermore", "moreover", "in addition", "notably", "importantly", "crucially", "overall",
    "in summary", "to summarize", "in short", "ultimately", "consequently", "as a result", "accordingly",
    "nevertheless", "nonetheless", "that said", "with that said", "conversely", "to be clear", "to clarify",
    "critically", "as such", "separately", "independently",
})

PRONOUNS = {
    "first_singular": {"i", "me", "my", "mine", "myself"},
    "first_plural": {"we", "us", "our", "ours", "ourselves"},
    "second": {"you", "your", "yours", "yourself", "yourselves"},
    "third_personal": {"he", "she", "him", "her", "his", "hers", "they", "them", "their", "theirs", "themselves"},
    "it": {"it", "its", "itself"},
}

VAGUE_QUANTIFIERS = (
    "a number of", "a lot of", "lots of", "a couple of", "a bunch of", "plenty of", "a handful of", "a variety of",
    "a range of", "a wide range of", "a few", "several", "various", "numerous", "multiple", "many", "some", "most",
    "few", "certain", "countless",
)
VAGUE_QUANTIFIERS_TO_FLAG = frozenset({
    "several", "various", "numerous", "multiple", "a number of", "a variety of", "a range of", "a wide range of",
    "countless", "a handful of",
})

STATIVE_PARTICIPLES = frozenset("""
support require need allow permit enable disable install locate base know design intend configure mount attach
connect include involve relate associate dedicate limit restrict isolate define specify name call label deprecate
document list link tie bind compose expect suppose prefer accept concern interest satisfy surprise confuse
""".split())

ABSTRACT_HYPERNYMS = frozenset("""
component mechanism system functionality feature behavior behaviour logic process scenario approach solution
implementation handling flow operation layer surface aspect situation context infrastructure framework workflow
pipeline entity element area piece
""".split())

BOOSTERS = frozenset("""
definitely certainly clearly obviously always never guaranteed undoubtedly surely deterministically reliably
""".split())
EVIDENCE_VERBS = frozenset({"verify", "confirm", "demonstrate", "prove", "reproduce", "observe", "test", "show"})

SELF_REFERENCE_RX = r"^(?:this|the) (?:pr|pull request|change|commit|patch|series|fix|mr|patchset|branch)\b"

PHATIC_OPENER_RX = (
    r"^(?:thanks|thank you|thx|ty|hi|hello|hey|dear|good catch|great (?:question|point|catch|idea)|nice catch|"
    r"sure|of course|apologies|sorry|i'?m sorry|happy to|glad|cheers|congrats|welcome|you'?re (?:absolutely )?right|"
    r"fair point|good point|excellent)\b"
)
PHATIC_CLOSER_RX = (
    r"(?:thanks|thank you|thx|cheers|hope (?:this|that|it) helps|let me know|feel free|happy to (?:help|adjust|change|"
    r"rework|update|make|address|split|drop)|looking forward|best regards|regards|any feedback|appreciate|please advise|"
    r"glad to|i'?m happy to|i am happy to|i'?d be happy to)"
)

QUBES_TERMS = {
    "qube": {"qube", "qubes"},
    "vm": {"vm", "vms"},
    "domain": {"domain", "domains", "domu", "domus"},
    "appvm": {"appvm", "appvms"},
    "app_qube": {"app qube", "app qubes"},
    "templatevm": {"templatevm", "templatevms"},
    "template": {"template", "templates"},
    "dispvm": {"dispvm", "dispvms"},
    "disposable": {"disposable", "disposables"},
    "netvm": {"netvm", "netvms"},
    "net_qube": {"net qube", "net qubes"},
}

COMMIT_FORMULAIC_RX = r"^(?:version\b|bump\b|update to\b|merge\b|release\b|v?\d+\.\d+|revert\s+\"|travis\b|ci\b|rebuild\b|update changelog\b)"
COMMIT_PREFIX_RX = r"^\s*(?:\[[^\]]{1,40}\]\s*)+|^\s*(?:[\w./+*{}-]+(?:\s*,\s*[\w./+*{}-]+)*\s*:\s+)+"

IRREGULAR_PAST = {
    "made": "make", "built": "build", "wrote": "write", "rewrote": "rewrite", "ran": "run", "got": "get",
    "kept": "keep", "left": "leave", "broke": "break", "took": "take", "gave": "give", "found": "find",
    "brought": "bring", "began": "begin", "chose": "choose", "drew": "draw", "fell": "fall", "held": "hold",
    "hid": "hide", "led": "lead", "lost": "lose", "met": "meet", "paid": "pay", "sent": "send", "sold": "sell",
    "spent": "spend", "stood": "stand", "threw": "throw", "understood": "understand", "went": "go", "won": "win",
    "forgot": "forget", "froze": "freeze", "overrode": "override", "undid": "undo", "rebuilt": "rebuild",
    "reran": "rerun", "taught": "teach", "thought": "think", "caught": "catch", "bought": "buy", "fed": "feed",
    "fled": "flee", "slept": "sleep", "swept": "sweep", "wound": "wind", "dealt": "deal", "meant": "mean",
    "shown": "show", "written": "write", "broken": "break", "taken": "take", "given": "give", "hidden": "hide",
    "chosen": "choose", "frozen": "freeze", "forgotten": "forget", "done": "do", "did": "do", "had": "have",
    "was": "be", "were": "be", "became": "become", "fixed": "fix",
}
NOUN_FIRST_AFTER = frozenset({"for", "of", "in", "to", "on", "with", "from"})
COMMIT_NOUN_STARTERS = frozenset("""
support fix update change test cleanup typo initial new better more less missing proper correct minor small
various several misc miscellaneous workaround improvements improvement refactoring refactor documentation docs
readme tests typos wip draft
""".split())
