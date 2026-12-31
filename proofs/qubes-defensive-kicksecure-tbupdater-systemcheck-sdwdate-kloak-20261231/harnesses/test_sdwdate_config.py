"""Run with SDWDATE_CHECKOUT pointing at an sdwdate checkout."""
import glob
import importlib.util
import os

import pytest

CONFIG_PY = os.path.join(
    os.environ["SDWDATE_CHECKOUT"],
    "usr/lib/python3/dist-packages/sdwdate/config.py",
)


@pytest.fixture
def config(tmp_path, monkeypatch):
    spec = importlib.util.spec_from_file_location("sdwdate_config", CONFIG_PY)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    conf = tmp_path / "50_user.conf"
    monkeypatch.setattr(os.path, "exists", lambda path: True)
    monkeypatch.setattr(glob, "glob", lambda pattern: [str(conf)])

    def write_ratio(value):
        conf.write_text("MAX_FAILURE_RATIO=" + value + "\n")
        return module.allowed_failures_config()

    module.write_ratio = write_ratio
    return module


@pytest.mark.parametrize("value", ["nan", "inf", "-inf", "7", "-0.5", "1.0001", "abc", ""])
def test_unusable_ratio_falls_back_to_default(config, value):
    assert config.write_ratio(value) == 0.34


@pytest.mark.parametrize("value", ["0", "0.5", "1", "0.34"])
def test_valid_ratio_is_kept(config, value):
    assert config.write_ratio(value) == float(value)


def test_nan_ratio_does_not_break_failure_calculation(config):
    ratio = config.write_ratio("nan")
    assert config.allowed_failures_calculate(ratio, 3, 10) == 1
