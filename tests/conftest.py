"""Every test writes in its own folder: no brain, no agent and no setting of the machine is read."""

import pytest


@pytest.fixture(autouse=True)
def isolated(tmp_path, monkeypatch):
    monkeypatch.setenv("BRAIN_HOME", str(tmp_path / "brain-home"))
    monkeypatch.setenv("CLAUDE_CONFIG_DIR", str(tmp_path / "claude-config"))
    monkeypatch.setenv("BRAIN_NOTIFY", "off")
    for var in ("BRAIN_ROOT", "BRAIN_PERSONAL", "CLAUDE_BRAIN_DIR", "BRAIN_PROJECTS", "BRAIN_PERMISSIONS",
                "BRAIN_ENGINE", "BRAIN_CONFIG"):
        monkeypatch.delenv(var, raising=False)
