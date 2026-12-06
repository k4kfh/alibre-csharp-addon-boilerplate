#requires -Version 5.1

<#
.SYNOPSIS
    Turns a copy of this boilerplate into your own add-on project.
.DESCRIPTION
    Rewrites project.psd1 with your details and new GUIDs, updates the LICENSE notice, and replaces the
    README and CHANGELOG with starting versions for your add-on. Review the result with git diff, then commit.
    After that, change the add-on's code in src\AddOn. Run this once, before your first release.
.PARAMETER AddOnName
    File and folder name, in letters and digits. For example: GearTools
.PARAMETER FriendlyName
    The name shown in Alibre. For example: Gear Tools
.PARAMETER Repository
    Your GitHub repository, as owner/name.
.PARAMETER Description
    One sentence about what the add-on does. It's the first line of the add-on's description in Alibre's
    Add-On Manager.
.PARAMETER License
    The name of your license. Defaults to MIT License. For another license, also replace the text in LICENSE.
.PARAMETER CopyrightText
    The Copyright field in Alibre's Add-On Manager. It must include your copyright notice. Defaults to the notice,
    the license name, and a link to your repository for the source code.
.PARAMETER DescriptionDetails
    Lines for the Add-On Manager's description, after Description and the version line. Defaults to links to your
    repository and to report a problem. Pass @() for none.
.EXAMPLE
    ./scripts/new-project.ps1 -AddOnName GearTools -FriendlyName "Gear Tools" -Repository you/gear-tools -Description "Creates gears."
.EXAMPLE
    ./scripts/new-project.ps1 -AddOnName GearTools -FriendlyName "Gear Tools" -Repository you/gear-tools -Description "Creates gears." -License "Proprietary" -CopyrightText "Copyright (c) 2026 you. All rights reserved." -DescriptionDetails @("Support : support@example.com")
#>
# Named options only, so a value given without its option name can't land in the wrong one.
[CmdletBinding(PositionalBinding = $false)]
param(
    [Parameter(Mandatory)] [ValidatePattern('^[A-Za-z][A-Za-z0-9]*$')] [string] $AddOnName,
    [Parameter(Mandatory)] [string] $FriendlyName,
    [Parameter(Mandatory)] [ValidatePattern('^[\w.-]+/[\w.-]+$')] [string] $Repository,
    [Parameter(Mandatory)] [string] $Description,
    [string] $License = 'MIT License',
    [string] $CopyrightText,
    [AllowEmptyCollection()] [string[]] $DescriptionDetails
)
$ErrorActionPreference = 'Stop'

foreach ($text in @($FriendlyName, $Description, $License, $CopyrightText) + @($DescriptionDetails)) {
    if ($text -match "[\r\n]") { throw 'Values must be single lines. Use -DescriptionDetails for more description lines.' }
}

$repo = Split-Path -Parent $PSScriptRoot
$current = Import-PowerShellDataFile -LiteralPath (Join-Path $repo 'project.psd1')
if ($current.SourceUrl -ne 'https://github.com/k4kfh/alibre-csharp-addon-boilerplate') {
    throw 'This project has already been set up. Edit project.psd1 directly.'
}

function Format-Value([string] $Text) { "'" + $Text.Replace("'", "''") + "'" }
function New-Guid-Text { '{' + [guid]::NewGuid().ToString().ToUpperInvariant() + '}' }

$publisher = $Repository.Split('/')[0]
$title = "$FriendlyName for Alibre Design"
$url = "https://github.com/$Repository"
$copyright = "Copyright (c) $((Get-Date).Year) $publisher"
if (-not $PSBoundParameters.ContainsKey('CopyrightText')) {
    $CopyrightText = "$copyright. Released under the $License. See $url for the full source code and license text."
}
if (-not $CopyrightText.Contains($copyright)) {
    throw "-CopyrightText must include the copyright notice '$copyright'."
}
if (-not $PSBoundParameters.ContainsKey('DescriptionDetails')) {
    $DescriptionDetails = @(
        "Add-On Documentation and Source Code : $url"
        "To Report a Problem : $url/issues/new"
    )
}
$detailsValue = if (@($DescriptionDetails).Count -eq 0) { '@()' } else {
    "@(`r`n" + ((@($DescriptionDetails) | ForEach-Object { '        ' + (Format-Value $_) }) -join "`r`n") + "`r`n    )"
}

# Edit the values in place so comments and keys added to project.psd1 carry over to new projects.
# Match the quoted value, not the line end: in .NET regex, $ doesn't match before the file's CRLF.
$projectPath = Join-Path $repo 'project.psd1'
$projectFile = [IO.File]::ReadAllText($projectPath)
function Set-Key([string] $Key, [string] $Value, [string] $Old = "'(?:[^']|'')*'") {
    $found = [regex]"(?m)^([ \t]*$Key[ \t]*=[ \t]*)$Old"
    if ($found.Matches($projectFile).Count -ne 1) { throw "project.psd1 must have exactly one $Key entry." }
    # An evaluator, because a replacement string would treat a `$` in a value as special.
    $script:projectFile = $found.Replace($projectFile, [Text.RegularExpressions.MatchEvaluator]{ param($m) $m.Groups[1].Value + $Value })
}
Set-Key AddOnName (Format-Value $AddOnName)
Set-Key FriendlyName (Format-Value $FriendlyName)
Set-Key Title (Format-Value $title)
Set-Key Description (Format-Value $Description)
Set-Key Publisher (Format-Value $publisher)
Set-Key Copyright (Format-Value $copyright)
Set-Key CopyrightText (Format-Value $CopyrightText)
# Either @() or @( ... ) ending at a line holding only a ), since a value can contain one.
Set-Key DescriptionDetails $detailsValue '@\(\)|@\(\r?\n(?:[^\r\n]*\r?\n)*?[ \t]*\)'
Set-Key SourceUrl (Format-Value $url)
Set-Key ReportProblemUrl (Format-Value "$url/issues/new")
Set-Key ReleasesUrl (Format-Value "$url/releases")
Set-Key Identifier (Format-Value (New-Guid-Text))
Set-Key InstallerAppId (Format-Value (New-Guid-Text))
Set-Key SdkCommit "''"
[IO.File]::WriteAllText($projectPath, $projectFile)

$licensePath = Join-Path $repo 'LICENSE'
$licenseFileText = [IO.File]::ReadAllText($licensePath)
[IO.File]::WriteAllText($licensePath, ($licenseFileText -replace 'Copyright \(c\) \d{4} .+', $copyright))

$readme = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'templates\README.md'))
$readme = $readme.Replace('{{Title}}', $title).Replace('{{FriendlyName}}', $FriendlyName).Replace('{{AddOnName}}', $AddOnName).
    Replace('{{Repository}}', $Repository).Replace('{{Description}}', $Description)
[IO.File]::WriteAllText((Join-Path $repo 'README.md'), $readme)

[IO.File]::WriteAllText((Join-Path $repo 'CHANGELOG.md'), @"
# Changelog

This project follows [Keep a Changelog](https://keepachangelog.com) and
[Semantic Versioning](https://semver.org).

## [Unreleased]

### Added

- The first version of $FriendlyName.

"@)

Write-Host "Set up $AddOnName with new GUIDs."
Write-Host ''
Write-Host "Alibre's Add-On Manager will show this, which you can change in project.psd1:"
Write-Host "  Copyright:   $CopyrightText"
Write-Host "  Description: $Description"
Write-Host '               Add-On Version : vX.Y.Z'
foreach ($line in @($DescriptionDetails)) { Write-Host "               $line" }
if ($License -ne 'MIT License') {
    Write-Host ''
    Write-Host "LICENSE still has the MIT License text. Replace it with your license's text, keeping the line '$copyright'." -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Next:'
Write-Host '  1. Replace TAG and COMMIT on the last line of README.md with the template version you started from.'
Write-Host '     See "Record the template version" in GETTING-STARTED.md.'
Write-Host '  2. Review the changes with git diff, and commit them.'
Write-Host '  3. Change the add-on in src\AddOn, starting with the button and window in AddOnInterface.cs.'
Write-Host '  4. Follow "Setting up compiling in CI" in BUILD-SYSTEM.md.'
