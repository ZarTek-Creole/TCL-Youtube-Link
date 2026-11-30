#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

failed=0
for test_file in tests/p0-*.tcl; do
    echo "==> ${test_file}"
    output="$(tclsh "${test_file}" 2>&1)" || failed=1
    printf '%s\n' "${output}"
    if ! grep -Eq 'Failed[[:space:]]+0' <<<"${output}"; then
        echo "Test report non vert: ${test_file}" >&2
        failed=1
    fi
done

if (( failed != 0 )); then
    exit 1
fi

echo "All Tcl regression harnesses passed."
