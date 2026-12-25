#Requires -Version 7
<#
.SYNOPSIS
  Kézi kiadás az npm-re: teszt, verzióemelés (ha kell), npm publish, tag, push.
.DESCRIPTION
  A 2FA-t az npm kéri be publikálás közben, ezért interaktív terminálból kell futtatni.
  Hiba után újra elindítható: ha a package.json verziója még nincs az npm-en, nem emel újra verziót, hanem azt adja
  ki; ha már kint van, de a tag pusholása elmaradt, azt pótolja.
.EXAMPLE
  ./scripts/release.ps1
.EXAMPLE
  ./scripts/release.ps1 -Bump minor -Yes
.EXAMPLE
  ./scripts/release.ps1 -Bump patch -DryRun
#>
[CmdletBinding()]
param(
  # Ha nincs megadva, a script megkérdezi
  [ValidateSet('patch', 'minor', 'major')][string]$Bump,
  # Nem kér megerősítést (a 2FA-t az npm ekkor is kéri)
  [switch]$Yes,
  # Csak ellenőriz, tesztel és kiírja a tervet
  [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
[Console]::OutputEncoding = [Text.UTF8Encoding]::new()

$branch = 'master'

function Write-Step([string]$Text) { Write-Host "`n==> $Text" -ForegroundColor Cyan }

# npm is called as npm.cmd: npm.ps1 evaluates the command line again in its own scope, where our variables are missing.
# Runs a native command and returns its stdout; throws when it fails
function Invoke-Native([string]$What, [scriptblock]$Command) {
  $global:LASTEXITCODE = 0
  $output = & $Command
  if ($LASTEXITCODE -ne 0) {
    if ($output) { Write-Host ($output -join "`n") }
    throw "$What nem sikerült (kilépési kód: $LASTEXITCODE)."
  }
  $output
}

function Get-Package { Get-Content -Raw -LiteralPath 'package.json' | ConvertFrom-Json }

# Commit of the tag on origin, or nothing. Our tags are lightweight, so the listed hash is the commit.
function Get-RemoteTagCommit([string]$Tag) {
  $line = Invoke-Native 'git ls-remote' { git ls-remote --tags origin "refs/tags/$Tag" }
  if ($line) { ($line -split '\s+')[0] }
}

function Push-Release([string]$Tag) {
  Write-Step "Push: $branch, $Tag"
  Invoke-Native 'git push' { git push --atomic origin $branch "refs/tags/$Tag" } | Out-Host
}

function Invoke-Release {
  Write-Step 'Ellenőrzés'
  foreach ($tool in 'git', 'npm.cmd') {
    if (-not (Get-Command $tool -ErrorAction Ignore)) { throw "Hiányzik: $tool" }
  }
  $activeBranch = Invoke-Native 'git branch' { git branch --show-current }
  if ($activeBranch -ne $branch) { throw "Kiadni csak a $branch branchről lehet, most ez az aktív: $activeBranch" }
  $dirty = Invoke-Native 'git status' { git status --porcelain }
  if ($dirty) { throw "Vannak nem commitolt változások:`n$($dirty -join "`n")" }
  Invoke-Native 'git fetch' { git fetch --tags --quiet origin } | Out-Null
  $behind = [int](Invoke-Native 'git rev-list' { git rev-list --count "HEAD..origin/$branch" })
  if ($behind -gt 0) { throw "A $branch $behind committal le van maradva az origin mögött. Előbb: git pull --rebase" }

  $package = Get-Package
  $name = $package.name
  $current = $package.version
  $tag = "v$current"
  $json = Invoke-Native 'Az npm lekérdezése' { npm.cmd view $name versions --json --prefer-online }
  $published = $current -in @($json -join "`n" | ConvertFrom-Json)
  $localTag = [bool](Invoke-Native 'git tag' { git tag --list $tag })
  $remoteTagCommit = Get-RemoteTagCommit $tag
  Write-Host "$name, jelenlegi verzió: $current"

  if ($published -and $localTag -and -not $remoteTagCommit) {
    Write-Host "A $current már kint van az npm-en, csak a tag pusholása maradt el." -ForegroundColor Yellow
    if ($DryRun) { Write-Host 'Próbafutás: semmi nem változott.'; return }
    Push-Release $tag
    Write-Host 'Kész. Új verzió kiadásához indítsd újra a scriptet.' -ForegroundColor Green
    return
  }

  if (-not $published) {
    Write-Host "A $current még nincs az npm-en: ezt adom ki, verzióemelés nélkül." -ForegroundColor Yellow
    $head = Invoke-Native 'git rev-parse' { git rev-parse HEAD }
    if ($remoteTagCommit -and $remoteTagCommit -ne $head) {
      throw "Az origin $tag tagje másik commitra mutat, pedig a verzió nem jelent meg. Ezt kézzel kell rendezni."
    }
  }

  $npmUser = npm.cmd whoami 2>$null
  if ($LASTEXITCODE -eq 0) { Write-Host "npm felhasználó: $npmUser" }
  elseif ($DryRun) { Write-Host 'Nem vagy bejelentkezve az npm-be. Kiadás előtt: npm login' -ForegroundColor Yellow }
  else { throw 'Nem vagy bejelentkezve az npm-be. Előbb: npm login' }

  Write-Step 'Teszt'
  if (-not (Test-Path 'node_modules')) {
    Invoke-Native 'npm install' { npm.cmd install --no-package-lock --no-audit --no-fund } | Out-Host
  }
  Invoke-Native 'A teszt' { npm.cmd test } | Out-Host

  Write-Step 'Terv'
  if ($published) {
    if ($localTag) {
      $changes = Invoke-Native 'git log' { git log --oneline "$tag..HEAD" }
      if ($changes) { Write-Host "Változások a $tag óta:`n$($changes -join "`n")" }
      else { Write-Host "Nincs változás a $tag óta." -ForegroundColor Yellow }
    }
    if (-not $Bump) {
      if ($Yes -or $DryRun) { throw 'A -Yes és a -DryRun mellé a -Bump is kell.' }
      $answer = (Read-Host 'Verzióemelés: patch / minor / major (Enter = patch, q = kilépés)').Trim()
      if ($answer -eq 'q') { Write-Host 'Megszakítva, semmi nem változott.'; return }
      $script:Bump = $answer ? $answer : 'patch'
    }
  }
  $what = $published ? "$name, $Bump emelés a $current verzióról" : "$name $current"
  Write-Host "$what -> npm publish (2FA) -> tag -> push"
  if ($DryRun) { Write-Host 'Próbafutás: semmi nem változott.'; return }
  if (-not $Yes -and (Read-Host 'Mehet? A kiadott verziószám többé nem használható fel újra (i/n)').Trim() -ne 'i') {
    Write-Host 'Megszakítva, semmi nem változott.'
    return
  }

  if ($published) {
    Write-Step 'Verzióemelés'
    try {
      Invoke-Native 'npm version' { npm.cmd version $Bump --no-git-tag-version } | Out-Host
      $message = "chore: release $((Get-Package).version)"
      Invoke-Native 'git commit' { git commit --quiet -m $message -- package.json } | Out-Host
    } catch {
      # The tree was clean, so this only drops the version bump
      git restore --staged --worktree -- package.json
      throw
    }
  }
  $version = (Get-Package).version
  $tag = "v$version"
  # Forced: a failed attempt may have left the tag on an earlier commit. It is pushed only after the publish.
  Invoke-Native 'git tag' { git tag --force $tag } | Out-Null

  Write-Step "npm publish: $name@$version"
  # Not through Invoke-Native: npm needs the terminal itself to ask for the 2FA code
  npm.cmd publish
  if ($LASTEXITCODE -ne 0) { throw "Az npm publish nem sikerült (kilépési kód: $LASTEXITCODE)." }

  Push-Release $tag
  Write-Host "`nKész: $name@$version" -ForegroundColor Green
  Write-Host "https://www.npmjs.com/package/$name/v/$version"
}

Push-Location (Split-Path $PSScriptRoot)
$exitCode = 0
try {
  Invoke-Release
} catch {
  Write-Host "`nHIBA: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host 'A hiba javítása után indítsd újra a scriptet: onnan folytatja, ahol tartott.'
  $exitCode = 1
} finally {
  Pop-Location
}
exit $exitCode
