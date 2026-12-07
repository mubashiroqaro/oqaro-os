
from pathlib import Path
import re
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


def test_build_uses_a_temporary_iso_before_publication():
    script = read("scripts/build-iso.sh")

    # Support either conventional uppercase or lowercase shell variables.
    assert re.search(
        r'(?m)^\s*(?:TMP_TARGET|tmp_target)="?\$(?:TARGET|target)\.partial"?\s*$',
        script,
    ), "Build must create a .partial ISO before publication."

    assert re.search(
        r'bash "\$ROOT/scripts/verify-iso\.sh" "\$(?:TMP_TARGET|tmp_target)"',
        script,
    ), "The temporary ISO must be structurally verified."

    assert re.search(
        r'mv "\$(?:TMP_TARGET|tmp_target)" "\$(?:TARGET|target)"',
        script,
    ), "The verified temporary ISO must be moved into its final location."


def test_build_verifies_before_publishing():
    script = read("scripts/build-iso.sh")

    verify = re.search(
        r'bash "\$ROOT/scripts/verify-iso\.sh" "\$(?:TMP_TARGET|tmp_target)"',
        script,
    )

    publish = re.search(
        r'mv "\$(?:TMP_TARGET|tmp_target)" "\$(?:TARGET|target)"',
        script,
    )

    assert verify is not None
    assert publish is not None
    assert verify.start() < publish.start(), (
        "ISO verification must happen before publication."
    )


def test_build_generates_checksum_after_publication():
    script = read("scripts/build-iso.sh")

    publish = re.search(
        r'mv "\$(?:TMP_TARGET|tmp_target)" "\$(?:TARGET|target)"',
        script,
    )

    checksum = re.search(
        r'sha256sum "\$(?:TARGET|target)" > "\$(?:TARGET|target)\.sha256"',
        script,
    )

    assert publish is not None
    assert checksum is not None
    assert publish.start() < checksum.start(), (
        "Checksum must be generated after ISO publication."
    )


def test_build_checks_temporary_policy_is_removed():
    script = read("scripts/build-iso.sh")

    assert "policy-rc.d" in script
    assert "filesystem.squashfs" in script


def test_build_checks_architecture_specific_bootloaders():
    script = read("scripts/build-iso.sh")

    assert 'BOOTLOADERS="grub-efi,syslinux"' in script
    assert 'BOOTLOADERS="grub-efi"' in script
    assert '--bootloaders "$BOOTLOADERS"' in script


def test_build_checks_systemd_configuration():
    script = read("scripts/build-iso.sh")

    assert "--initsystem systemd" in script
    assert 'LB_INITSYSTEM="systemd"' in script


def test_verifier_does_not_claim_vm_boot_success():
    script = read("scripts/verify-iso.sh")

    assert "Boot testing is still required" in script


def test_release_version_is_current():
    assert read("VERSION").strip() == "1.3.0-cloud-preview"
