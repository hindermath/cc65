#!/usr/bin/env bash
# DE: Gemeinsamer PowerShell-Lauf fuer Bash. Hilfe steht in der Manpage.
# EN: Shared PowerShell runner for Bash. See the manual for help.
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ ${1:-} == '-h' || ${1:-} == '--help' ]]; then
    printf '%s\n' 'DE: Siehe docs/man/invoke-cc65-fix-validation.1 oder invoke-cc65-fix-validation.1 im Paket.'
    printf '%s\n' 'EN: See docs/man/invoke-cc65-fix-validation.1 or invoke-cc65-fix-validation.1 in the kit.'
    printf '%s\n' 'pwsh -NoProfile -File Invoke-CC65FixValidation.ps1 -Mode Preflight -PackageDirectory PATH'
    exit 0
fi
exec pwsh -NoProfile -File "$script_dir/Invoke-CC65FixValidation.ps1" "$@"
