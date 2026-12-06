#!/usr/bin/env bash
set -euo pipefail
VERSION="0.3.0-dev"
usage() {
  cat <<USAGE
OQARO OS command line $VERSION
Usage: oqaro <command>

Commands:
  version       Show OS release information
  welcome       Open OQARO Welcome
  settings      Open OQARO Settings
  files         Open the file manager
  terminal      Open a terminal
  update        Refresh package indexes (asks for administrator access)
  help          Show this help
USAGE
}
case "${1:-help}" in
  version) . /etc/os-release 2>/dev/null || true; printf '%s %s\n' "${PRETTY_NAME:-OQARO OS}" "$VERSION" ;;
  welcome) exec /usr/local/bin/oqaro-welcome ;;
  settings) exec /usr/local/bin/oqaro-settings ;;
  files) exec dolphin ;;
  terminal) exec konsole ;;
  update) exec pkexec apt-get update ;;
  help|-h|--help) usage ;;
  *) echo "Unknown command: $1" >&2; usage >&2; exit 2 ;;
esac
