#!/usr/bin/env python3
"""usage: template_gate.py TREE
Publishes a template that has been in testing for one day to the stable
repository and prints what TemplateBuilderPlugin.run() does."""
import datetime
import sys
import tempfile
from pathlib import Path

import yaml

tree = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(tree))

from qubesbuilder.common import PROJECT_PATH
from qubesbuilder.config import Config
from qubesbuilder.plugins.template import TemplateBuilderPlugin, TemplateError

tmp = Path(tempfile.mkdtemp())
cfg = Config(PROJECT_PATH / "tests/builder-ci.yml")
cfg.set("artifacts-dir", str(tmp))
cfg.set("executor", {"type": "local"})
template = cfg.get_templates(["fedora-43-minimal"])[0]
cfg.templates_dir.mkdir(parents=True)
now = datetime.datetime.now(datetime.UTC)
yesterday = now - datetime.timedelta(days=1)
info = {
    "timestamp": now.strftime("%Y%m%d%H%M"),
    "rpms": ["qubes-template-fedora-43-minimal.noarch.rpm"],
    "repository-publish": [
        {
            "name": "templates-itl-testing",
            "timestamp": yesterday.strftime("%Y%m%d%H%M"),
        }
    ],
}
for stage in ("build", "publish"):
    (cfg.templates_dir / f"fedora-43-minimal.{stage}.yml").write_text(
        yaml.dump(info)
    )
plugin = TemplateBuilderPlugin(template=template, config=cfg, stage="publish")
try:
    result = plugin.run(repository_publish="templates-itl")
    print(f"publish to templates-itl after 1 day in testing: returned {result!r}, no error, the caller sees success")
except TemplateError as e:
    print(f"publish to templates-itl after 1 day in testing: TemplateError: {e}")

# the RPM DB check of the publish stage: a DB of another key must not count
info["repository-publish"][0]["timestamp"] = (
    now - datetime.timedelta(days=10)
).strftime("%Y%m%d%H%M")
for stage in ("build", "publish"):
    (cfg.templates_dir / f"fedora-43-minimal.{stage}.yml").write_text(
        yaml.dump(info)
    )
(cfg.templates_dir / "rpmdb" / "0123456789ABCDEF0123456789ABCDEF01234567").mkdir(
    parents=True
)
plugin = TemplateBuilderPlugin(template=template, config=cfg, stage="publish")
try:
    plugin.run(repository_publish="templates-itl")
    print("publish with an RPM DB of another key: DB ACCEPTED, went on")
except TemplateError as e:
    if "RPM DB" in str(e):
        print(f"publish with an RPM DB of another key: refused: {e}")
    else:
        print("publish with an RPM DB of another key: DB ACCEPTED, went on and stopped later")
