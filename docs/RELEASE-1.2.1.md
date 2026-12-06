# OQARO OS 1.2.1 — Apple Silicon build-kit repair

This maintenance release repairs the Apple Silicon test-kit packaging issue discovered during the first Docker build attempt.

- The complete project tree is included in the Apple Silicon test kit, including `scripts/install-build-deps-debian.sh`.
- Build preflight now checks every required build script before invoking live-build.
- The macOS launcher reports missing project files clearly.
- Docker engine availability is checked explicitly.
- Low Docker memory produces an actionable warning before the build starts.

The release remains a source/build kit. An ARM64 ISO is not included until a real build completes and passes ISO verification.
