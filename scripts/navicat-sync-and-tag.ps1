param(
  [switch]$Push,
  [switch]$TagRelease,
  [string]$UpstreamRemote = "upstream",
  [string]$UpstreamBranch = "main",
  [string]$ForkRemote = "origin"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $repoRoot

$branch = (git rev-parse --abbrev-ref HEAD).Trim()
if ($branch -ne "navicat-17") {
  throw "Please switch to 'navicat-17' before running this script (current: $branch)."
}

$dirty = git status --porcelain
if ($dirty) {
  throw "Working tree has uncommitted changes. Commit or stash them first."
}

Write-Host "[1/4] Fetching $UpstreamRemote/$UpstreamBranch..." -ForegroundColor Cyan
git fetch $UpstreamRemote $UpstreamBranch --tags
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$behind = [int](git rev-list --count "HEAD..$UpstreamRemote/$UpstreamBranch").Trim()
if ($behind -eq 0) {
  Write-Host "Already up to date with $UpstreamRemote/$UpstreamBranch." -ForegroundColor Green
} else {
  Write-Host "[2/4] Merging $behind new commits from $UpstreamRemote/$UpstreamBranch..." -ForegroundColor Cyan
  git merge --no-edit "$UpstreamRemote/$UpstreamBranch"
  if ($LASTEXITCODE -ne 0) {
    Write-Host "Merge conflict detected. Resolve conflicts, commit, then re-run tests." -ForegroundColor Yellow
    exit $LASTEXITCODE
  }
}

Write-Host "[3/4] Running Navicat UI regression tests..." -ForegroundColor Cyan
pnpm.cmd vitest run `
  apps/desktop/src/lib/app/__tests__/uiShell.spec.ts `
  apps/desktop/src/components/layout/navicat/__tests__/ `
  apps/desktop/src/components/grid/__tests__/DataGridColumnHeader.columnColor.spec.ts
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

if ($Push -or $TagRelease) {
  Write-Host "[4/4] Pushing navicat-17 to $ForkRemote..." -ForegroundColor Cyan
  git push $ForkRemote navicat-17
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

if ($TagRelease) {
  $pkg = Get-Content (Join-Path $repoRoot "package.json") -Raw | ConvertFrom-Json
  $baseVersion = ($pkg.version -split "-")[0]
  $stamp = Get-Date -Format "yyyyMMdd"
  $seq = 1
  do {
    $tag = "v$baseVersion-navicat.$stamp.$seq"
    $exists = git tag -l $tag
    $seq++
  } while ($exists)

  Write-Host "Creating and pushing release tag $tag..." -ForegroundColor Green
  git tag $tag
  git push $ForkRemote $tag
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  Write-Host "Done! GitHub Actions will now build & publish release $tag." -ForegroundColor Green
} else {
  Write-Host "[4/4] Sync verified locally. Pass -Push or -TagRelease when ready to publish." -ForegroundColor Green
}
