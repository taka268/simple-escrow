#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTRACT="${ROOT_DIR}/contracts/SimpleEscrow.sol"
OUT_DIR="${ROOT_DIR}/build"

if ! command -v solc >/dev/null 2>&1; then
  printf 'solc not found; install solc 0.8.20 or newer\n' >&2
  exit 1
fi

mkdir -p "${OUT_DIR}"
solc --version
solc --bin --abi "${CONTRACT}" -o "${OUT_DIR}" --overwrite
printf 'artifacts written to %s\n' "${OUT_DIR}"
