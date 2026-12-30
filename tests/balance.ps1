# Luau CLI relative require can fail inside a Windows folder with Cyrillic
# characters. Inline the unmodified source modules into a temporary test entry.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$test = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'balance.luau')
foreach ($module in 'shared/Balance', 'server/Ledger', 'server/Piles') {
    $code = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root "src/$module.luau")
    $test = $test.Replace(('require("../src/{0}")' -f $module), "(function()`n$code`nend)()")
}
$file = 'balance-' + [guid]::NewGuid().ToString('N') + '.luau'
Push-Location -LiteralPath $PSScriptRoot
try {
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot $file), $test, [Text.UTF8Encoding]::new($false))
    $result = & (Join-Path $root 'tools/luau.exe') $file
    if ($LASTEXITCODE -ne 0) { throw 'Balance tests failed.' }
} finally {
    Remove-Item -LiteralPath (Join-Path $PSScriptRoot $file) -ErrorAction SilentlyContinue
    Pop-Location
}
$result
