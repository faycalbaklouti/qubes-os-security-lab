"""One review: both lanes look for defects, then each lane tries to refute the other lane's findings."""

import getpass
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path
from typing import ClassVar, Final, assert_never

from pydantic import BaseModel, ConfigDict, TypeAdapter

from qsr import analyzers, lanes, prompts, source
from qsr.schema import FROZEN, FinderReport, Finding, Lane, RefuterReport, Verdict

OTHER: Final = {Lane.CLAUDE: Lane.GEMINI, Lane.GEMINI: Lane.CLAUDE}
REFUTERS_AT_ONCE: Final = 4
ATTEMPTS: Final = 2


@dataclass(frozen=True, slots=True)
class Plan:
    """What to review, where the record goes, and the time limit of each reviewer call."""

    target: source.Target
    files: tuple[str, ...]
    out: Path
    minutes: int


class Checked(BaseModel):
    """A finding and the other lane's answer on it: its report, or why it gave none."""

    model_config: ClassVar[ConfigDict] = FROZEN
    reporter: Lane
    refuter: Lane
    finding: Finding
    outcome: RefuterReport | str


@dataclass(frozen=True, slots=True)
class RefuteJob:
    """One finding to hand to the other lane."""

    reporter: Lane
    number: int
    finding: Finding


def _tree(plan: Plan, name: str, lane: Lane) -> Path:
    owner = lanes.LANE_USER[lane]
    tree = source.unpack(plan.target, plan.out / name, owner)
    source.put(tree, owner, "analyzers.txt", (plan.out / "analyzers.txt").read_text())
    if plan.target.base is not None:
        source.put(tree, owner, "change.diff", source.change_diff(plan.target))
    return tree


def _ask[T: BaseModel](out: Path, run: lanes.LaneRun, schema: type[T]) -> T | str:
    tag = run.workdir.name
    reasons: list[str] = []
    for attempt in range(1, ATTEMPTS + 1):
        try:
            answer = lanes.ask(run, schema)
        except lanes.LaneError as error:
            record = f"{tag}.attempt{attempt}.raw.txt"
            _ = (out / record).write_text(error.raw)
            reasons.append(f"{error.reason} (see {record})")
            continue
        _ = (out / f"{tag}.raw.txt").write_text(answer.raw)
        _ = (out / f"{tag}.json").write_text(answer.value.model_dump_json(indent=1))
        return answer.value
    return "; then ".join(reasons)


def _find(plan: Plan, lane: Lane) -> FinderReport | str:
    tree = _tree(plan, f"find-{lane}", lane)
    run = lanes.LaneRun(lane, prompts.finder(plan.target, plan.files), tree, plan.minutes)
    return _ask(plan.out, run, FinderReport)


def _refute(plan: Plan, job: RefuteJob) -> Checked:
    lane = OTHER[job.reporter]
    tree = _tree(plan, f"refute-{lane}-of-{job.reporter}-{job.number}", lane)
    outcome = _ask(plan.out, lanes.LaneRun(lane, prompts.refuter(job.finding), tree, plan.minutes), RefuterReport)
    return Checked(reporter=job.reporter, refuter=lane, finding=job.finding, outcome=outcome)


def run(plan: Plan) -> tuple[dict[Lane, FinderReport | str], list[Checked]]:
    """Run both finders at once, then hand every finding to the other lane."""
    tree = source.unpack(plan.target, plan.out / "analyzer-tree", getpass.getuser())
    _ = (plan.out / "analyzers.txt").write_text(analyzers.run(tree, plan.files))

    def find(lane: Lane) -> FinderReport | str:
        return _find(plan, lane)

    def refute(job: RefuteJob) -> Checked:
        return _refute(plan, job)

    with ThreadPoolExecutor(max_workers=len(Lane)) as pool:
        found = dict(zip(Lane, pool.map(find, Lane), strict=True))
    jobs = [
        RefuteJob(lane, number, finding)
        for lane, report in answered(found)
        for number, finding in enumerate(report.findings, 1)
    ]
    with ThreadPoolExecutor(max_workers=REFUTERS_AT_ONCE) as pool:
        checked = list(pool.map(refute, jobs))
    _ = (plan.out / "checked.json").write_bytes(TypeAdapter(list[Checked]).dump_json(checked, indent=1))
    return found, checked


def answered(found: dict[Lane, FinderReport | str]) -> list[tuple[Lane, FinderReport]]:
    """Return the lanes whose finder gave a valid answer, with that answer."""
    reports: list[tuple[Lane, FinderReport]] = []
    for lane, report in found.items():
        match report:
            case FinderReport():
                reports.append((lane, report))
            case str():
                pass
            case _:
                assert_never(report)
    return reports


def survived(checked: Checked) -> bool:
    """Tell whether the other lane confirmed the finding, at least in part, inside the threat model."""
    match checked.outcome:
        case RefuterReport(verdict=verdict, in_threat_model=inside):
            return inside and verdict in {Verdict.CONFIRMED, Verdict.PARTLY}
        case str():
            return False
        case _:
            assert_never(checked.outcome)
