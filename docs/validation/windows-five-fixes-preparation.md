# Vorbereitungsnachweis / Preparation evidence

DE: Die Windows-Prüfung ist vorbereitet. Die gewählte Runtime ist
PowerShell 7 mit nativen MinGW-w64-x86-/x64-Werkzeugen und GNU Make über
`cmd.exe`. Diese Wahl erlaubt denselben Makefile-Testweg wie bei den
lokalen Korrekturen und prüft beide `size_t`-Breiten. Vier Fix-Stände
bleiben unverändert; der Divisionsstand enthält zusätzlich den
Testnachtrag `49bc33727`. Die Vorbereitung führt keine Windows-Abnahme aus.

EN: Windows validation is prepared using PowerShell 7, native MinGW-w64
x86/x64 tools and GNU Make through `cmd.exe`. This selection preserves
the Makefile test route used for the local corrections and covers both
`size_t` widths. Four fix states are unchanged; the division state also
includes test follow-up `49bc33727`. Preparation does not perform Windows
acceptance.

DE: Lokal bestanden sind PowerShell-Syntaxprüfung, Bash-Syntaxprüfung,
Prüfsummenprüfung über beide Aufrufwege und der macOS-Ablauftest über alle
fünf frischen Quell-Exporte. Ergebnis ist `MacSmokePassed` mit
`windows = false` und `focusedOnly = true`. Gemessen wurden 8-Bit-char,
32-Bit-int und je 64 Bit für long, size_t und Zeiger. Die Fallzahlen
sind 18, 22, 22, 8 und 13. Zusätzlich liefen 22 sp65-CLI-Aufrufe und die
ld65-Allokationskontrollen für Größen null bis 16. Der x86-Overflow-Guard
ist auf diesem Host als `NotApplicable64Bit` gekennzeichnet.

EN: Local checks passed for PowerShell syntax, Bash syntax, checksums
through both entry points and the macOS workflow smoke test over all five
fresh source exports. The result is `MacSmokePassed` with `windows = false`
and `focusedOnly = true`. Measured widths are 8-bit char, 32-bit int and
64 bits each for long, size_t and pointers. Case counts are 18, 22, 22,
8 and 13. The run also checked 22 sp65 CLI reads and ld65 allocation
controls for sizes zero through 16. The x86 overflow guard is marked
`NotApplicable64Bit` on this host.

DE: Negative Prüfungen bestätigen die Ablehnung einer veränderten
Laufdatei, einer veränderten Quell-ZIP und einer nicht passenden gemessenen
Hostbreite. Nach dem Hostbreitenfehler wurde die ursprüngliche
Umgebungsvariable wiederhergestellt. Der Bash-Wrapper verwendet denselben
PowerShell-Cmdlet-Lauf. Die Endpaket-Dateien werden beim Verpacken gegen
die geprüften Runner- und Probequellen abgeglichen.

EN: Negative checks confirm rejection of a modified runner asset,
a modified source ZIP and a mismatched measured host width. Original
environment settings were restored after the ABI failure. The Bash
wrapper uses the same PowerShell cmdlet runner. Final package files are
compared with the checked runner and probe sources during packaging.

DE: Die vorhandenen vollständigen Regressionen der fünf Fixes sind in
deren Commit-Nachweisen dokumentiert. Der neue Runner wurde im lokalen
Smoke-Test mit `-FocusedOnly` ausgeführt. Seine vollständigen Windows-
Profile, `SHELL=cmd`, Toolchain-Auflösung und x86-Overflow-Ausführung
bleiben bis zum nativen Windows-Lauf ungeprüft. Ein MSVC- oder Windows-
Sanitizer-Nachweis entsteht durch diese Vorbereitung nicht.

EN: Existing full regressions for the five fixes are documented in their
commit evidence. The new runner's local smoke test used `-FocusedOnly`.
Its complete Windows profiles, `SHELL=cmd`, toolchain resolution and x86
overflow execution remain unverified until native Windows execution.
This preparation establishes no MSVC or Windows sanitizer evidence.

DE: Maßgebliche Anleitung und Abnahmekriterien stehen in
`windows-five-fixes.md`, exakte Quell-IDs in `windows-five-fixes.json`.
Paket- und Laufdaten sind gemäß `.gitignore` generierte lokale Ausgaben.
NIST SSDF, CWE Top 25 und die dort dokumentierte Standards-Anwendbarkeit
gelten auch für diesen Vorbereitungsnachweis. Windows bleibt ausdrücklich
der spätere Arbeitsschritt.

EN: Authoritative instructions and acceptance criteria are in
`windows-five-fixes.md`, with exact source IDs in `windows-five-fixes.json`.
Package and run data are generated local output under `.gitignore`.
NIST SSDF, CWE Top 25 and the standards applicability recorded there also
apply to this preparation evidence. Windows remains the later work step.

## Aktualisierung nach Testerweiterung / Refresh after test extension

DE: Der Divisionsstand ist jetzt
`49bc33727c824da1045696739debc3f4f854e380`, mit Elterncommit
`fe25dce9dd290e274c68e92adf7c5015bf978dc6` und unveränderter gemeinsamer
Fork-Basis. Die 18 Divisionsläufe enthalten nun 3042 Einzelprüfungen,
einschließlich `/` und `%` mit `100U`. Elterncommit und Basis-Abstammung
werden beim Export geprüft; beide Ablehnungsfälle wurden lokal getestet.
Die vier anderen Quell-ZIPs haben dieselben Commit-IDs und SHA-256-Werte
wie im bisherigen Paket. Die Testdatei im neuen Divisions-ZIP stimmt
bytegenau mit der committeten Testerweiterung überein.

EN: The division state is now
`49bc33727c824da1045696739debc3f4f854e380`, with parent commit
`fe25dce9dd290e274c68e92adf7c5015bf978dc6` and the unchanged shared fork
base. Its 18 runs now contain 3042 individual checks, including `/` and `%`
with `100U`. Export verifies parent identity and base ancestry; both
rejection cases were tested locally. The four other source ZIPs retain
the previous package's commit IDs and SHA-256 values. The test file in
the new division ZIP matches the committed test extension byte for byte.

DE: Das aktualisierte Paket besteht erneut Preflight über PowerShell
und Bash sowie den vollständigen Ablauf mit `-MacSmoke -FocusedOnly`.
Der Lauf `run-20261224T102009475Z-c75ae346` meldet `MacSmokePassed` für
alle fünf Quellstände, insgesamt 83 gezielte Testläufe, zusätzlich 22
sp65-CLI-Aufrufe und die ld65-Allokationskontrollen. Die vollständige
Testsuite wurde in diesem Paket-Probelauf nicht ausgeführt. Gemessen
wurden unverändert 8/32/64/64/64 Bit für char/int/long/size_t/Zeiger.
`windows = false`; die native Windows-Abnahme bleibt offen.

EN: The updated package again passes PowerShell and Bash preflight and
the complete workflow with `-MacSmoke -FocusedOnly`. Run
`run-20261224T102009475Z-c75ae346` reports `MacSmokePassed` for all five
source states: 83 focused test runs, plus 22 sp65 CLI reads and the ld65
allocation controls. This package smoke test did not run the full suite.
Measured widths remain 8/32/64/64/64 bits for char/int/long/size_t/pointers.
`windows = false`; native Windows acceptance remains pending.

DE: Der ältere Vorbereitungsnachweis und seine drei negativen Prüfungen
bleiben historisch erhalten. `negative-tests.json` der Aktualisierung
enthält die beiden neuen Prüfungen zu Elterncommit und Basis-Abstammung.
LP7 bleibt unverändert und unveröffentlicht. Es erfolgte kein Push, PR
oder öffentlicher Kommentar.

EN: The earlier preparation evidence and its three negative tests remain
historical evidence. The refresh's `negative-tests.json` records the two
new parent and base-ancestry checks. LP7 remains unchanged and unpublished.
No push, PR or public comment was made.
