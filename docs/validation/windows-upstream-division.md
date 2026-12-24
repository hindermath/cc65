# Windows-Pruefung des Upstream-Divisionsfixes / Windows division validation

## Umfang / Scope

DE: Dieses eigenstaendige Offline-Paket prueft ausschliesslich Commit
`9ffab1f1a5a77742df564bad7f7cacfecf18b66d` auf Basis
`568b49d4794efd9e65b376452a2ea2883dde4363`. Der Git-Export enthaelt den
Upstream-Quellstand mit der Divisionskorrektur und den Tests. LP7,
PR #3075 und die vier anderen Sicherheitskorrekturen werden nicht
hinzugemischt. Das vorhandene Fuenf-Fixes-Paket bleibt unveraendert.
Windows-Pruefungen sind noch nicht ausgefuehrt.

EN: This independent offline kit validates only commit
`9ffab1f1a5a77742df564bad7f7cacfecf18b66d` on base
`568b49d4794efd9e65b376452a2ea2883dde4363`. The Git export contains
upstream sources with the division fix and tests. It adds neither LP7,
PR #3075 nor the four other security fixes. The existing five-fixes kit
remains unchanged. Windows validation has not run yet.

DE: Fuer `/` und `%` prueft `divmod-conversion.c` 19 Wertepaarungen mit
je acht Kontrollen sowie 17 Literal-/Cast-Faelle. Neun Optionen und zwei
Simulatorziele ergeben 18 Laeufe mit je 169 Pruefungen, insgesamt 3042.
Darunter sind `-30000 / 100U == 355` und `-30000 % 100U == 36`.
Der konstante gemeinsame Zieltyp wird vor der Operation angewendet.

EN: For `/` and `%`, `divmod-conversion.c` checks 19 operand pairs with
eight controls each plus 17 literal/cast cases. Nine options and two
simulator targets produce 18 runs with 169 checks each, totaling 3042.
Cases include `-30000 / 100U == 355` and `-30000 % 100U == 36`.
The common target type is applied before the constant operation.

## Voraussetzungen / Prerequisites

DE: Vorhandenes Windows, PowerShell 7, natives GNU Make und native
MinGW-w64-Toolchains fuer x64 und x86 verwenden. Jede Toolchain muss
`gcc.exe` und `ar.exe` enthalten. GNU Make muss als `mingw32-make.exe`
oder `make.exe` im PATH stehen. Das Paket installiert nichts und
benoetigt beim Prueflauf weder Git noch Netzwerk oder eine cc65-Installation.
WSL/MSYS-Programme und MSVC sind keine nachgewiesenen Ersatzprofile.

EN: Use installed Windows, PowerShell 7, native GNU Make and native
MinGW-w64 x64 and x86 toolchains. Each toolchain must contain `gcc.exe`
and `ar.exe`. GNU Make must be on PATH as `mingw32-make.exe` or `make.exe`.
The kit installs nothing. Validation requires no Git, network or installed
cc65. WSL/MSYS programs and MSVC are not validated substitute profiles.

## Ausfuehrung / Execution

DE: Das aeussere ZIP etwa nach `C:\cc65-division-kit` entpacken; das innere
ZIP unter `sources/` geschlossen lassen. Einen kurzen Ausgabepfad ohne
Leerzeichen verwenden. Toolchain-Pfade an die vorhandene Installation
anpassen. Zunaechst die Quellen und Laufdateien pruefen:

EN: Extract the outer ZIP to a location such as `C:\cc65-division-kit`;
leave the inner ZIP under `sources/` closed. Use a short output path
without spaces. Adjust toolchain paths to the installed tools. First
check source and runner files:

```powershell
pwsh -NoProfile -File .\Invoke-CC65DivisionValidation.ps1 -Mode Preflight
```

DE: Anschliessend beide Profile vollstaendig ausfuehren. Fuer jeden Lauf
wird ein neues Quellverzeichnis angelegt. Standardmaessig folgen auf den
Host-Build und `make libtest` die gezielten Tests und `make test`.
Der gesamte Quellstand wird frisch gebaut; es werden keine vorhandenen
Binaerdateien wiederverwendet.

EN: Then run both full profiles. Each run creates a new source directory.
By default, the host build and `make libtest` are followed by focused tests
and `make test`. All sources build fresh; existing binaries are not reused.

```powershell
pwsh -NoProfile -File .\Invoke-CC65DivisionValidation.ps1 `
  -ToolchainBin C:\mingw64\bin -HostBits 64 -OutputRoot C:\cc65-division-runs

pwsh -NoProfile -File .\Invoke-CC65DivisionValidation.ps1 `
  -ToolchainBin C:\mingw32\bin -HostBits 32 -OutputRoot C:\cc65-division-runs
```

DE: Bei Bedarf `-Jobs 2` ergaenzen. `-FocusedOnly` laesst die vollstaendige
Testsuite aus und erzeugt lediglich einen Teilnachweis. Ein Abbruch oder
Fehler gilt als unvollstaendiges Profil. Umgebungsvariablen werden auch
im Fehlerfall restauriert. Es erfolgen weder Upload, Push noch Merge.

EN: Add `-Jobs 2` if needed. `-FocusedOnly` omits the full suite and
produces partial evidence only. An aborted or failed run is an incomplete
profile. Environment variables are restored even after failure. The
runner performs no upload, push or merge.

## Abnahme / Acceptance

DE: Fuer die native Windows-Abnahme werden zwei `summary.json` benoetigt,
je eines fuer x64 und x86. Beide muessen `result = WindowsProfilePassed`,
den exakten Commit, `windows = true`, `macSmoke = false`,
`focusedOnly = false`, `build/focused/full = Passed`, `cases = 18` und
`totalChecks = 3042` melden. Die C-Probe muss in beiden Profilen
`charBits = 8`, `intBits = 32` und `longBits = 32` messen. Fuer x64
muessen `sizeBits/pointerBits = 64`, fuer x86 beide `32` sein.

EN: Native Windows acceptance requires two `summary.json` files, one
for x64 and one for x86. Both must report `result = WindowsProfilePassed`,
the exact commit, `windows = true`, `macSmoke = false`,
`focusedOnly = false`, `build/focused/full = Passed`, `cases = 18` and
`totalChecks = 3042`. The C probe must measure `charBits = 8`,
`intBits = 32` and `longBits = 32` for both. x64 requires
`sizeBits/pointerBits = 64`; x86 requires both to be `32`.

DE: `commands.csv` enthaelt Befehle, Exitcodes und Protokollpfade.
Erwartete Fehler unter `test/todo` bleiben bekannte Fehler. Die Pruefung
ist ein Funktions- und ABI-Nachweis, kein Windows-Sanitizer- oder
MSVC-Nachweis. Ein lokaler Lauf mit `-MacSmoke -FocusedOnly` meldet
`MacSmokePassed` und `windows = false`; er ersetzt keine Windows-Abnahme.

EN: `commands.csv` records commands, exit codes and log paths. Expected
failures in `test/todo` remain known defects. Validation establishes
functional and ABI evidence, not Windows sanitizer or MSVC evidence.
A local `-MacSmoke -FocusedOnly` run reports `MacSmokePassed` and
`windows = false`; it does not replace Windows acceptance.

## Quellen, Paketpflege und Governance / Sources, packaging and governance

DE: Das Paket aus dem separaten Vorbereitungszweig mit einem neuen
Zielverzeichnis erzeugen. PowerShell-Hilfe und Manpage beschreiben alle
Parameter. Der Bash-Wrapper verwendet denselben PowerShell-Lauf.

EN: Create the kit from the separate preparation branch using a new
destination directory. PowerShell help and the manual describe every
parameter. The Bash wrapper uses the same PowerShell runner.

```powershell
pwsh -NoProfile -File scripts/Invoke-CC65DivisionValidation.ps1 `
  -Mode Package -PackageDirectory /private/tmp/cc65-division-kit-new
```

DE: `manifest.json` bindet Git-Quelle und Laufdateien mit SHA-256.
Die beiden geaenderten C-Dateien werden zusaetzlich gegen feste
Inhaltshashes geprueft. Pruefsummen erkennen Aenderungen, ersetzen aber
nicht den vertrauten lokalen Uebergabekanal. `components.json` ist das
maschinell lesbare SBOM-Komponenteninventar einschliesslich externer
Voraussetzungen, ohne SPDX-/CycloneDX-Konformitaets- oder Lizenzauditbehauptung.
Die nativen Werkzeugversionen werden je Lauf protokolliert.

EN: `manifest.json` binds Git sources and runner assets using SHA-256.
Both modified C files also have pinned content hashes. Checksums detect
changes but do not replace the trusted local handover channel.
`components.json` is the machine-readable SBOM component inventory,
including external prerequisites, without claiming SPDX/CycloneDX
conformance or a license audit. Native tool versions are recorded per run.

DE: NIST SSDF und CWE Top 25 gelten. C89/6502-Assembly ist gemaess
Verfassung fuer die Zielkompatibilitaet erforderlich. Secure-C-Review,
Quellbindung, Makefile-Kettenpruefung und Artefakthygiene kompensieren die
Nicht-MSL-Basis. Geprueft wurden Stamm-, `src/`-, `libsrc/`-, `test/`-
und `test/val/`-Makefiles. Ausgaben unter `bin/`, `wrk/`, `lib/`,
`libwrk/` und `testwrk/` sind gemaess `.gitignore` generiert.
ASVS/Zero Trust: N/A, lokaler Offline-Test ohne Dienstaenderung.
AI-SBOM: N/A, KI nur als Entwicklungswerkzeug. SBOM-Inventar: anwendbar,
siehe `components.json`. Neue SLSA-CI-Provenance: N/A, kein CI-Lauf;
Quell- und Dateiprovenance ist im Manifest dokumentiert. VEX: N/A, keine
CVE-Bewertung. STRIDE-Tampering betrifft geaenderte Pruefeingaben;
CAPEC: N/A ohne neue Angriffspfad-Untersuchung. SAMM, OWASP Cheat Sheets,
Proactive Controls und OpenSSF Scorecard bleiben ergaenzende Leitlinien.
Regulatorische Auslieferungsbewertung: N/A, lokale Vorbereitung ohne
Veroeffentlichung oder Kundenuebergabe. Diese Vorbereitung erteilt keine
Push-, PR- oder Kommentarfreigabe. Downloads wird nicht verwendet.

EN: NIST SSDF and CWE Top 25 apply. The constitution requires C89/6502
assembly for target compatibility. Secure-C review, source binding,
Makefile-chain review and artifact hygiene compensate for the non-MSL
baseline. Root, `src/`, `libsrc/`, `test/` and `test/val/` Makefiles were
reviewed. `.gitignore` marks `bin/`, `wrk/`, `lib/`, `libwrk/` and
`testwrk/` outputs as generated. ASVS/Zero Trust: N/A, local offline test
without service changes. AI-SBOM: N/A, development tooling only.
SBOM inventory applies; see `components.json`. New SLSA CI provenance:
N/A, no CI run; the manifest records source and file provenance. VEX:
N/A, no CVE evaluation. STRIDE tampering covers altered test inputs;
CAPEC: N/A without new attack-path research. SAMM, OWASP Cheat Sheets,
Proactive Controls and OpenSSF Scorecard remain supporting guidance.
Regulatory distribution assessment: N/A, local preparation without
publication or customer handover. Preparation grants no push, PR or
comment permission. Downloads is not used.
