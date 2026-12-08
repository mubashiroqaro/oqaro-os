from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]


def read(relative_path):
    return (ROOT / relative_path).read_text(
        encoding="utf-8"
    )


def test_iso_verifier_requires_an_image_argument():
    result = subprocess.run(
        [
            "bash",
            str(ROOT / "scripts/verify-iso.sh")
        ],
        capture_output=True,
        text=True,
    )

    assert result.returncode == 2
    assert "Usage:" in result.stderr


def test_iso_verifier_checks_live_payload_and_boot_record():
    script = read("scripts/verify-iso.sh")

    required_tokens = (
        'xorriso -indev "$IMAGE" -lsl /live',
        "filesystem.squashfs",
        "vmlinuz",
        "initrd.img",
        "-report_el_torito",
        "sha256sum",
    )

    for token in required_tokens:
        assert token in script

    # Reject the previous unsupported xorriso command.
    assert "-find / -type f -print" not in script

    # FAT 8.3 directory listings split the extension into a separate column.
    # Verify the actual path by extracting it, not by grepping mdir's display.
    assert 'mcopy -i "$EFI_IMAGE" "::/EFI/BOOT/$EFI_LOADER"' in script
    assert 'for cmd in xorriso sha256sum grep mdir mcopy mktemp;' in script
    assert 'grep -Fqi "$EFI_LOADER" <<< "$EFI_LISTING"' not in script


def test_build_stages_and_verifies_temporary_iso_before_publish():
    script = read("scripts/build-iso.sh")

    assert re.search(
        r'TMP_TARGET="\$TARGET\.partial"',
        script
    )

    verify = script.find(
        'bash "$ROOT/scripts/verify-iso.sh" "$TMP_TARGET" "$ARCH"'
    )

    publish = script.find(
        'mv -f -- "$TMP_TARGET" "$TARGET"'
    )

    assert verify >= 0
    assert publish >= 0
    assert verify < publish


def test_build_requires_squashfs_extraction_and_inspection():
    script = read("scripts/build-iso.sh")

    assert "xorriso -osirrox on -indev" in script

    assert (
        "-extract /live/filesystem.squashfs"
        in script
    )

    assert "unsquashfs -ll" in script

    assert (
        "Could not extract filesystem.squashfs"
        in script
    )


def test_build_generates_checksum_after_publication():
    script = read("scripts/build-iso.sh")

    publish = script.find(
        'mv -f -- "$TMP_TARGET" "$TARGET"'
    )

    checksum_publish = script.find(
        'mv -f -- "$TMP_CHECKSUM" "$FINAL_CHECKSUM"'
    )

    assert publish >= 0
    assert checksum_publish > publish

    assert 'sha256sum "$TMP_TARGET"' in script


def test_build_has_systemd_and_architecture_bootloaders():
    script = read("scripts/build-iso.sh")

    assert "--initsystem systemd" in script

    assert 'BOOTLOADERS="grub-efi,syslinux"' in script

    assert 'BOOTLOADERS="grub-efi"' in script

    assert '--bootloaders "$BOOTLOADERS"' in script


def test_build_preserves_failure_log():
    script = read("scripts/build-iso.sh")

    assert (
        'lb build 2>&1 | tee "$LOG"'
        in script
    )

    assert 'tail -n 250 "$LOG"' in script

    assert 'exit "$BUILD_STATUS"' in script


def test_verifier_does_not_claim_vm_boot_success():
    script = read("scripts/verify-iso.sh")

    assert "Boot testing is still required" in script

    assert "does not prove" in script

    assert "boots successfully" in script

    assert "virtual machine boot" in script

    assert "installer testing" in script


def test_release_version_is_current():
    version = read("VERSION").strip()

    assert version == "1.3.0-cloud-preview"
