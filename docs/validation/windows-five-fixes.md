# Windows-Prüfung der fünf Korrekturen / Windows validation of five fixes

## Zweck und Stand / Purpose and status

DE: Dieses Offline-Paket prüft jeden der fünf lokalen Commits einzeln.
Die Quellen werden frisch aus einem durch SHA-256 gebundenen Git-Export
entpackt. Windows-Prüfungen sind noch nicht durchgeführt. Es werden weder
Pakete installiert noch Daten hochgeladen oder Git-Zweige verändert.

EN: This offline kit checks each of the five local commits separately.
Sources are freshly extracted from SHA-256-bound Git exports. Windows
validation has not run yet. The runner installs no packages, uploads no
data and changes no Git branches.

| Fix | Exact commit | Focused cases |
| --- | --- | ---: |
| Division | `49bc33727c824da1045696739debc3f4f854e380` | 18 simulator runs |
| grc65 | `fd2db5e665e07403e83ed08ad313c5b2eaa02f9a` | 22 |
| sp65 | `a0b6aa653084b00c2954902770895784b3390c18` | 22 plus 22 CLI reads |
| ld65 | `432aa1903a8cf968b1e3d138207dedfbe8c6443e` | 8 plus allocation controls |
| ar65 | `63bf20d479a95214176303e3318852c000c1e9c8` | 13 |

DE: Alle fünf Quellstände haben die gemeinsame Fork-Basis
`d4816793df20e829ba2f311483a3a1513c8d2733`. Die 18 Divisionsläufe
enthalten zusammen 3042 Einzelprüfungen (169 je Lauf), einschließlich
Division und Modulo mit `100U` sowie zusätzlicher Cast-Kontrollen.
Der Divisionsstand enthält den ursprünglichen Fix `fe25dce9d` und den
Testnachtrag `49bc33727`. Der Paketexport prüft den exakten Elterncommit
und die Abstammung von der gemeinsamen Basis. Dies ist ein Test der isolierten
Fixes auf dieser Fork-Basis. Eine spätere Kombination oder neue
Upstream-Basis benötigt eigene Evidenz.

EN: All five source states share fork base
`d4816793df20e829ba2f311483a3a1513c8d2733`. The 18 division runs contain
3042 individual checks (169 per run), including division and modulo with
`100U` and additional cast controls. The division state includes original
fix `fe25dce9d` and test follow-up `49bc33727`. Package export checks the
exact parent commit and ancestry from the shared base.
This validates isolated fixes on this fork base.
A later combination or a new upstream base needs its own evidence.

## Voraussetzungen / Prerequisites

DE: Benötigt werden Windows, PowerShell 7, natives GNU Make und zwei
bereits installierte MinGW-w64-Toolchains für x64 und x86. Jede Toolchain
muss `gcc.exe` und `ar.exe` enthalten. GNU Make muss als
`mingw32-make.exe` oder `make.exe` im PATH stehen. Git, Netzwerkzugriff
und eine vorhandene cc65-Installation sind beim Prüflauf nicht nötig.
Die vorhandene GitHub-MSVC-CI wird durch dieses Paket nicht nachgewiesen.

EN: Requires Windows, PowerShell 7, native GNU Make and two already
installed MinGW-w64 toolchains for x64 and x86. Each toolchain must
provide `gcc.exe` and `ar.exe`. GNU Make must be on PATH as
`mingw32-make.exe` or `make.exe`. Running the kit requires no Git,
network access or installed cc65. This kit does not establish evidence
for the existing GitHub MSVC CI.

DE: In einen kurzen lokalen Pfad entpacken, etwa `C:\cc65-kit`.
Die inneren ZIP-Dateien unter `sources/` geschlossen lassen. Der
Ausgabeordner darf wegen eines unquotierten absoluten Pfades im vorhandenen
ar65-Test-Makefile keine Leerzeichen enthalten. Die Toolchain-Pfade in den
folgenden Beispielen an die bereits installierten Verzeichnisse anpassen.

EN: Extract to a short local path such as `C:\cc65-kit`. Leave the inner
ZIP files in `sources/` closed. The output path must contain no spaces
because the existing ar65 test Makefile uses an unquoted absolute path.
Adjust the example toolchain paths to the installed directories.

## Ausführung auf Windows / Execution on Windows

DE: Zuerst Quellen und Laufdateien prüfen. Die Prüfsummen erkennen
Änderungen an den Paketdateien. Das Paket selbst muss aus dem bekannten
lokalen Übergabekanal stammen.

EN: First check sources and runner assets. Checksums detect changes to
package files. Obtain the kit itself through the known local handover.

```powershell
pwsh -NoProfile -File .\Invoke-CC65FixValidation.ps1 -Mode Preflight
```

DE: Beide Profile vollständig ausführen, jeweils mit eigenem frisch
erzeugtem Laufverzeichnis. Standardmäßig laufen Build, Testbibliotheken,
gezielte Tests und anschließend `make test` für jeden Commit.

EN: Run both complete profiles, each in a newly created run directory.
By default, every commit gets a build, test libraries, focused tests and
then `make test`.

```powershell
pwsh -NoProfile -File .\Invoke-CC65FixValidation.ps1 `
  -ToolchainBin C:\mingw64\bin -HostBits 64 -OutputRoot C:\cc65-runs

pwsh -NoProfile -File .\Invoke-CC65FixValidation.ps1 `
  -ToolchainBin C:\mingw32\bin -HostBits 32 -OutputRoot C:\cc65-runs
```

DE: Bei begrenzten Ressourcen `-Jobs 2` ergänzen. `-FocusedOnly` lässt
die vollständige Regression aus und erzeugt ausschließlich einen
Teilnachweis. Ein Abbruch oder Fehler bleibt ein unvollständiges Profil.
Die ursprünglichen Umgebungsvariablen werden auch bei Fehlern restauriert.

EN: Add `-Jobs 2` when resources are limited. `-FocusedOnly` omits the
full regression and produces partial evidence. An aborted or failed run
leaves the profile incomplete. Original environment variables are restored
even after an error.

## Abnahme und Grenzen / Acceptance and limitations

DE: Für die vollständige Windows-Prüfung müssen zwei `summary.json`
vorliegen, jeweils mit `result = WindowsProfilePassed`, `windows = true`,
`macSmoke = false`, allen fünf Commit-IDs, Build/Focused/Full jeweils
`Passed` und den erwarteten Fallzahlen. Ein C-Programm muss für beide
Profile `charBits = 8`, `intBits = 32` und `longBits = 32` melden.
`sizeBits` und `pointerBits` müssen im x64-Profil 64 und im x86-Profil
32 sein. Im x86-Profil ist zusätzlich
`allocationGuard = Passed32Bit` erforderlich. Im x64-Profil ist dieser
Guard als `NotApplicable64Bit` gekennzeichnet.

EN: Complete Windows validation requires two `summary.json` files with
`result = WindowsProfilePassed`, `windows = true`, `macSmoke = false`,
all five commit IDs, Build/Focused/Full marked `Passed` and expected case
counts. A C probe must report `charBits = 8`, `intBits = 32` and
`longBits = 32` for both. `sizeBits` and `pointerBits` must be 64 for x64
and 32 for x86. The x86 profile additionally requires
`allocationGuard = Passed32Bit`. The x64 profile marks that guard
`NotApplicable64Bit`.

DE: Der zusätzliche ld65-Test ruft die produktive Funktion `NewFragment`
mit kontrollierten Error-/Allokator-Stubs auf. Er prüft kleine
Allokationen und auf x86 die Ablehnung von UINT_MAX vor der Allokation.
Damit wird kein mehrgigabytegroßer Speicherblock angefordert. Er ergänzt
die acht vollständigen Linker-CLI-Tests.

EN: The additional ld65 test calls production `NewFragment` with
controlled error/allocator stubs. It checks small allocations and, on
x86, rejection of UINT_MAX before allocation. It requests no multi-GB
memory block and complements the eight full linker CLI tests.

DE: `commands.csv` enthält Befehle, Exitcodes und Protokollpfade. Die
bekannten erwarteten Fehler unter `test/todo` sind keine behobenen Fehler.
Die vorhandenen macOS-ASan-/UBSan-Nachweise sind in den Quellständen
dokumentiert. Dieses Paket ergänzt native Windows-Funktions- und
ABI-Nachweise, ohne einen Windows-Sanitizerlauf zu behaupten.

EN: `commands.csv` records commands, exit codes and log paths. Existing
expected failures under `test/todo` remain known defects. Prior macOS
ASan/UBSan evidence is documented in the source exports. This kit adds
native Windows functional and ABI evidence without claiming a Windows
sanitizer run.

## Paketpflege und lokaler Probelauf / Packaging and local smoke test

DE: Im Vorbereitungszweig auf dem Mac das Paket aus vorhandenen lokalen
Git-Objekten erzeugen. Das Zielverzeichnis muss neu sein.

EN: On the Mac preparation branch, create the kit from existing local
Git objects. The destination directory must be new.

```powershell
pwsh -NoProfile -File scripts/Invoke-CC65FixValidation.ps1 `
  -Mode Package -PackageDirectory /private/tmp/cc65-kit-new
```

DE: Für Bash stehen dieselben PowerShell-Parameter über den Wrapper zur
Verfügung. `-MacSmoke -FocusedOnly` ist ein expliziter macOS-Ablauftest
mit dem Ergebnis `MacSmokePassed`. Er ersetzt keine Windows-Abnahme.

EN: Bash can use the same PowerShell parameters through the wrapper.
`-MacSmoke -FocusedOnly` explicitly tests the workflow on macOS and
returns `MacSmokePassed`. It does not replace Windows acceptance.

```bash
bash scripts/Invoke-CC65FixValidation.sh -Mode Preflight \
  -PackageDirectory /private/tmp/cc65-kit-new
```

## Governance und Evidenz / Governance and evidence

DE: NIST SSDF und CWE Top 25 gelten. C89/6502-Assembly ist gemäß
Verfassung für Toolchain-/Zielkompatibilität erforderlich. Exakte
Quellbindung, Secure-C-Review, Build-Kettenprüfung und Artefakthygiene
kompensieren diese Nicht-MSL-Basis. Geprüfte Quellen sind die Stamm-,
`src/`-, `libsrc/`- und betroffenen `test/`-Makefiles sowie die vorhandene
Windows-CI. `bin/`, `wrk/`, `lib/`, `libwrk/` und `testwrk/` sind gemäß
Stamm-`.gitignore` generiert. Paket und Laufdaten gehören nach `testwrk/`
oder in ein ausdrücklich gewähltes externes Ausgabeverzeichnis.

EN: NIST SSDF and CWE Top 25 apply. The constitution requires C89/6502
assembly for toolchain/target compatibility. Exact source binding,
Secure-C review, build-chain review and artifact hygiene compensate for
the non-MSL baseline. Reviewed sources include root, `src/`, `libsrc/`
and affected `test/` Makefiles plus existing Windows CI. Root `.gitignore`
marks `bin/`, `wrk/`, `lib/`, `libwrk/` and `testwrk/` as generated.
Place packages and results under `testwrk/` or an explicitly selected
external output directory.

DE: ASVS und Zero Trust sind N/A für den lokalen Offline-Test. AI-SBOM
ist N/A für reine Entwicklungswerkzeug-Nutzung. Neue SBOM-/SLSA-Artefakte
sind N/A ohne Release oder CI-Änderung, VEX ohne bewertete zugewiesene CVE.
STRIDE-Tampering betrifft die Quellbindung und geänderte Prüfeingaben.
CAPEC ist für den Runner N/A ohne neue Angriffspfad-Untersuchung. SAMM,
OWASP Cheat Sheets, Proactive Controls und OpenSSF Scorecard bleiben
ergänzende Leitlinien. Regulatorische Auslieferungsbewertung ist N/A für
diese lokale Vorbereitung ohne Veröffentlichung oder Kundenübergabe.

EN: ASVS and Zero Trust are N/A for this local offline test. AI-SBOM is
N/A for development tooling only. New SBOM/SLSA artifacts are N/A without
a release or CI change, and VEX without an evaluated assigned CVE.
STRIDE tampering covers source binding and altered test inputs. CAPEC
is N/A for the runner without new attack-path research. SAMM, OWASP Cheat
Sheets, Proactive Controls and OpenSSF Scorecard remain supporting
guidance. Regulatory distribution assessment is N/A for local preparation
without publication or customer handover.
