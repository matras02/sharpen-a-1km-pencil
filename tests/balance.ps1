# Luau CLI relative require can fail inside a Windows folder with Cyrillic
# characters. Inline the unmodified source modules into a temporary test entry.
param([switch]$Short)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$test = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot 'balance.luau')
foreach ($fileName in 'black.luau', 'surface.luau', 'basin_shape.luau') {
    $test += "`ndo`n" + (Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $PSScriptRoot $fileName)) + "`nend`n"
}
foreach ($module in 'shared/Balance', 'shared/Surface', 'server/Ledger', 'server/Piles') {
    $code = Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root "src/$module.luau")
    if ($Short -and $module -eq 'shared/Balance') {
        # Select the game's own test setting in the temporary copy only.
        $setting = '(?m)^B\.testMode\s*=\s*(false|true)\b'
        if ($code -notmatch $setting) { throw 'Balance.testMode setting not found.' }
        $code = $code -replace $setting, 'B.testMode = true'
    }
    $test = $test.Replace(('require("../src/{0}")' -f $module), "(function()`n$code`nend)()")
}
$file = 'balance-' + [guid]::NewGuid().ToString('N') + '.luau'
Push-Location -LiteralPath $PSScriptRoot
try {
    [IO.File]::WriteAllText((Join-Path $PSScriptRoot $file), $test, [Text.UTF8Encoding]::new($false))
    $result = & (Join-Path $root 'tools/luau.exe') -O2 --codegen $file
    if ($LASTEXITCODE -ne 0) { throw 'Balance tests failed.' }
} finally {
    Remove-Item -LiteralPath (Join-Path $PSScriptRoot $file) -ErrorAction SilentlyContinue
    Pop-Location
}
$result
