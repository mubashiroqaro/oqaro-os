from pathlib import Path
import ast

ROOT = Path(__file__).resolve().parents[1]

def test_python_sources_parse():
    for path in (ROOT / "apps").rglob("*.py"):
        ast.parse(path.read_text(encoding="utf-8"), filename=str(path))

def test_build_scripts_exist_and_executable():
    for name in ("build-iso.sh", "install-build-deps-debian.sh"):
        path = ROOT / "scripts" / name
        assert path.is_file()
        assert path.stat().st_mode & 0o111

def test_architecture_document_does_not_claim_generic_mac_boot():
    doc = (ROOT / "docs/ARCHITECTURE.md").read_text()
    assert "not a valid universal Mac installer" in doc
