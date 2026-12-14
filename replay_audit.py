"""Check the imports in both the outer test and the duplicate-report subprocess."""
import hashlib
import importlib.metadata
from pathlib import Path
import sys
import zipfile

import pytest
import _pytest.fixtures


def pytest_load_initial_conftests(args):
    # fnmatch_lines includes all subprocess stdout in the failure. Omit the elapsed time.
    if "--show-fixture-duplicates" in args:
        args.insert(0, "-qq")
        print("REPLAY_OPTION --show-fixture-duplicates uses -qq to omit timing")


def pytest_sessionstart(session):
    dist = importlib.metadata.distribution("pytest")
    archive = Path("/inputs/change.whl")
    plugin = session.config.pluginmanager.get_plugin("pytest-fixture-tools")
    plugin_path = Path(plugin.__file__)
    with zipfile.ZipFile(archive) as wheel:
        for module in (pytest, _pytest.fixtures):
            path = Path(module.__file__)
            if path.read_bytes() != wheel.read(path.relative_to(dist.locate_file("")).as_posix()):
                raise RuntimeError(f"Unexpected pytest import {path}")
    print("REPLAY_IMPORT", "duplicates" if session.config.option.show_fixture_duplicates else "outer",
          sys.executable, sys.version.split()[0], pytest.__version__, pytest.__file__,
          _pytest.fixtures.__file__, hashlib.sha256(archive.read_bytes()).hexdigest(),
          plugin_path, hashlib.sha256(plugin_path.read_bytes()).hexdigest(), flush=True)
