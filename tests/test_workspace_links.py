"""The workspace's own routing must keep resolving.

The repository documents itself in AGENTS.md, CONTEXT.md and the per-folder
CONTEXT.md contracts. Each contract names exact input paths, and the entry file
links to the files it routes to. This test runs the link checker over the whole
repository, so a moved or renamed file fails CI instead of quietly sending a
reader to a missing path.

Run with:
    python -m pytest tests -q
"""

import subprocess
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
CHECKER = REPO_ROOT / "scripts" / "check_workspace_links.py"


def test_every_link_and_contract_input_resolves():
    """No routing file points at a file that does not exist."""
    result = subprocess.run(
        [sys.executable, str(CHECKER), str(REPO_ROOT)],
        capture_output=True,
        text=True,
        cwd=REPO_ROOT,
    )
    assert result.returncode == 0, (
        "broken links or contract inputs:\n" + result.stdout + result.stderr
    )


def test_the_entry_files_exist():
    """The catalog is present: a reader can orient from the root alone."""
    for name in ("AGENTS.md", "CONTEXT.md"):
        assert (REPO_ROOT / name).is_file(), f"{name} is missing"
    for folder in ("scripts", "sql", "data", "docs"):
        assert (REPO_ROOT / folder / "CONTEXT.md").is_file(), (
            f"{folder}/CONTEXT.md is missing"
        )
