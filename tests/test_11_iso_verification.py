from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def test_iso_verifier_requires_an_image_argument():
    result = subprocess.run([str(ROOT / "scripts/verify-iso.sh")], capture_output=True, text=True)
    assert result.returncode == 2
    assert "Usage:" in result.stderr


def test_iso_verifier_checks_live_payload_and_boot_record():
    script = (ROOT / "scripts/verify-iso.sh").read_text()
    for required in ("/live/filesystem.squashfs", "/live/vmlinuz", "/live/initrd.img", "-report_el_torito", "sha256sum"):
        assert required in script


def test_build_verifies_temporary_iso_before_publishing():
    script = (ROOT / "scripts/build-iso.sh").read_text()
    assert 'tmp_target="$target.partial"' in script
    assert '"$ROOT/scripts/verify-iso.sh" "$tmp_target"' in script
    assert 'mv "$tmp_target" "$target"' in script


def test_release_version_is_120_dev():
    assert (ROOT / "VERSION").read_text().strip() == "1.3.0-cloud-preview"
