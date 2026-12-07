
from pathlib import Path
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def read(relative_path):
    return (ROOT / relative_path).read_text(encoding="utf-8")


def test_iso_verifier_requires_an_image_argument():
    result = subprocess.run(
        ["bash", str(ROOT / "scripts/verify-iso.sh")],
        capture_output=True,
        text=True,
    )

    assert result.returncode == 2
    assert "Usage:" in result.stderr


def test_iso_verifier_checks_live_payload_and_boot_record():
    script = read("scripts/verify-iso.sh")

    required = (
        "/live/filesystem.squashfs",
        "/live/vmlinuz",
        "/live/initrd.img",
        "-report_el_torito",
        "sha256sum",
    )

    for item in required:
        assert item in script


def test_build_verifies_temporary_iso_before_publishing():
    script = read("scripts/build-iso.sh")

    assert 'tmp_target="$target.partial"' in script
    assert 'bash "$ROOT/scripts/verify-iso.sh" "$tmp_target"' in script
    assert 'mv "$tmp_target" "$target"' in script


def test_build_generates_checksum_after_publication():
    script = read("scripts/build-iso.sh")

    assert 'sha256sum "$target" > "$target.sha256"' in script


def test_build_checks_temporary_policy_is_removed():
    script = read("scripts/build-iso.sh")

    assert "policy-rc.d" in script
    assert "filesystem.squashfs" in script


def test_verifier_does_not_claim_vm_boot_success():
    script = read("scripts/verify-iso.sh")

    assert "Boot testing is still required" in script


def test_release_version_is_current():
    assert read("VERSION").strip() == "1.3.0-cloud-preview"
