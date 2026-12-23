# ==============================================================================
# merge_hobby_scripts.ps1
# Automatically extracts PowerShell script blocks from all "response part *.txt"
# files in:
#   F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\project note\android version\project notes\tasks\0-from github\milestones\1 - Add notes - feature\add color note daily functions to mobile app #150\AI\14 - prompt\response
# and merges them into one runnable script:
#   F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current\upgrade_hobby_merged.ps1
# ==============================================================================

$ErrorActionPreference = "Stop"

$PromptDir = 'F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\project note\android version\project notes\tasks\0-from github\milestones\1 - Add notes - feature\add color note daily functions to mobile app #150\AI\14 - prompt\response'
$TargetScriptsDir = 'F:\Linux-Windows-Files\1-learning\1-Java-Ecosystem\1-Projects\Diet_Tracker\Diet-Tracker\projects\Android-version\powershell-scripts\current'

if (-not (Test-Path -LiteralPath $PromptDir)) {
    throw "Response folder not found: $PromptDir"
}
if (-not (Test-Path -LiteralPath $TargetScriptsDir)) {
    New-Item -ItemType Directory -Path $TargetScriptsDir -Force | Out-Null
}

$Utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$PartFiles = Get-ChildItem -LiteralPath $PromptDir -Filter "response part *.txt" |
    Sort-Object {
        if ($_.Name -match '(\d+)') { [int]$matches[1] } else { 999 }
    }

if (-not $PartFiles -or $PartFiles.Count -eq 0) {
    throw "No 'response part *.txt' files found in: $PromptDir"
}

function Extract-PowerShellScriptBlock {
    param(
        [Parameter(Mandatory = $true)][string]$FilePath
    )
    if (-not (Test-Path -LiteralPath $FilePath)) {
        throw "Missing file: $FilePath"
    }

    $raw = [System.IO.File]::ReadAllText($FilePath, [System.Text.Encoding]::UTF8)
    $normalized = $raw.Replace("`r`n", "`n").Replace("`r", "`n")

    $pattern = '(?m)^```powershell[ \t]*\n([\s\S]*?)^```[ \t]*(?:\n|$)'
    $matches = [System.Text.RegularExpressions.Regex]::Matches($normalized, $pattern)

    if ($matches.Count -gt 0) {
        $best = ""
        foreach ($m in $matches) {
            $candidate = $m.Groups[1].Value.TrimEnd()
            if ($candidate.Length -gt $best.Length) {
                $best = $candidate
            }
        }
        if ($best -match '\$ErrorActionPreference') {
            return $best
        }
    }

    if ($normalized -match '\$ErrorActionPreference') {
        return $normalized.Trim()
    }

    throw "Could not find a PowerShell script block inside: $FilePath"
}

$ExtractedParts = New-Object System.Collections.Generic.List[string]
$PartIndex = 1

foreach ($fileObj in $PartFiles) {
    Write-Host "[READ] Extracting PowerShell script from: $($fileObj.Name)" -ForegroundColor Cyan
    $scriptCode = Extract-PowerShellScriptBlock -FilePath $fileObj.FullName
    $header = @"
# ------------------------------------------------------------------------------
# MERGED PART $PartIndex (from $($fileObj.Name))
# ------------------------------------------------------------------------------
"@
    $ExtractedParts.Add($header + "`n" + $scriptCode)
    $PartIndex++
}

$MergedBanner = @'
# ==============================================================================
# upgrade_hobby_merged.ps1
# Auto-merged from response part files
# ==============================================================================
'@

$MergedBody = $MergedBanner + "`n`n" + ($ExtractedParts -join "`n`n")
$MergedBodyCrLf = $MergedBody.Replace("`n", "`r`n") + "`r`n"

$OutMergedInScripts = Join-Path $TargetScriptsDir "upgrade_hobby_merged.ps1"
$OutMergedInPrompt  = Join-Path $PromptDir "upgrade_hobby_merged.ps1"

[System.IO.File]::WriteAllText($OutMergedInScripts, $MergedBodyCrLf, $Utf8NoBom)
[System.IO.File]::WriteAllText($OutMergedInPrompt, $MergedBodyCrLf, $Utf8NoBom)

Write-Host ""
Write-Host "[OK] Merged $($PartFiles.Count) file(s) into:" -ForegroundColor Green
Write-Host "  1) $OutMergedInScripts" -ForegroundColor White
Write-Host "  2) $OutMergedInPrompt" -ForegroundColor White
Write-Host ""
Write-Host "Now run the merged script & verify build/tests:" -ForegroundColor Yellow
Write-Host "  cd '$TargetScriptsDir'" -ForegroundColor White
Write-Host "  .\upgrade_hobby_merged.ps1" -ForegroundColor White
Write-Host "  cd ..\.." -ForegroundColor White
Write-Host "  .\gradlew.bat testDebugUnitTest assembleDebug" -ForegroundColor White