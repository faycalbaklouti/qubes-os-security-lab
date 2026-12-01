"""Command line: `qsr-review REPO [--rev R] [--base B] [--focus PATH ...] [--minutes N]`."""

from datetime import UTC, datetime
from pathlib import Path
from typing import Annotated, Final

import typer

from qsr import report, review, source

RUNS: Final = Path("/srv/qubes-lab/harness/runs")
app = typer.Typer(add_completion=False)


@app.command()
def main(
    repo: Annotated[str, typer.Argument(help="Repository name under /srv/qubes-lab/repos, or a path.")],
    rev: Annotated[str | None, typer.Option(help="Revision to review. Default: upstream default branch.")] = None,
    base: Annotated[str | None, typer.Option(help="Review only the change from this revision to --rev.")] = None,
    focus: Annotated[list[str] | None, typer.Option(help="File or folder to review. Repeat for more.")] = None,
    minutes: Annotated[int, typer.Option(help="Time limit of each reviewer call.")] = 40,
) -> None:
    """Review a Qubes repository with two model families that try to disprove each other's findings."""
    target = source.resolve(repo, rev, base, fetch=rev is None)
    files = source.focus_files(target, focus or [])
    if not files:
        message = "no files in scope"
        raise typer.BadParameter(message)
    out = RUNS / f"{datetime.now(UTC):%Y%m%dT%H%M%SZ}-{target.repo.name}-{target.rev[:10]}"
    out.mkdir(parents=True)
    plan = review.Plan(target, files, out, minutes)
    found, checked = review.run(plan)
    _ = (out / "REPORT.md").write_text(report.write(plan, found, checked))
    typer.echo(f"report: {out / 'REPORT.md'}")
    typer.echo(f"accepted by both model families: {sum(map(review.survived, checked))} of {len(checked)} findings")
