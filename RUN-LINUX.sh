#!/usr/bin/env bash
set -Eeuo pipefail
cd "$(dirname "$0")"
echo "SuSu DNS - Linux host preparation"
echo "This prepares Docker prerequisites only."
echo "It does NOT install the SuSu DNS application."
echo
exec bash scripts/prepare-debian.sh
