# Type-checks, lints and runs the unit tests.
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot\.."
. "$PSScriptRoot\toolchain.ps1"
foreach ($verb in 'check', 'lint', 'test') {
    "== blood $verb"
    blood $verb
    if ($LASTEXITCODE) { throw "blood $verb failed." }
}
