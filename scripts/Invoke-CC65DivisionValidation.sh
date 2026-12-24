#!/usr/bin/env bash
# DE: Gemeinsamer PowerShell-Lauf. Hilfe steht in der Manpage.
# EN: Shared PowerShell runner. See the manual for help.
set -euo pipefail
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
if [[ ${1:-} == '-h' || ${1:-} == '--help' ]]; then
    printf '%s\n' 'DE: Siehe invoke-cc65-division-validation.1 oder PowerShell Get-Help -Full.'
    printf '%s\n' 'EN: See invoke-cc65-division-validation.1 or PowerShell Get-Help -Full.'
    printf '%s\n' 'pwsh -NoProfile -File Invoke-CC65DivisionValidation.ps1 -Mode Preflight'
    exit 0
fi
exec pwsh -NoProfile -File "$script_dir/Invoke-CC65DivisionValidation.ps1" "$@"
