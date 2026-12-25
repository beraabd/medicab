<#
.SYNOPSIS
  Initial import of the repository: copies ONE member's part of the project into their clone.

.DESCRIPTION
  The project was developed outside GitHub. To publish it, each member pushes their own part
  in their own pull request. This script copies exactly the files of one part from the full
  project folder (-Source) into the member's git clone (-Dest, default: this repository).
  Removed by the last DevOps pull request once the import is done.

.EXAMPLE
  # List the parts
  .\scripts\import-part.ps1 -Source C:\Users\me\Downloads\cabinet-medical-main -List
  # Copy the backend-1 part into this clone
  .\scripts\import-part.ps1 -Source C:\Users\me\Downloads\cabinet-medical-main -Part backend-1
  # Check that every file of the project belongs to exactly one part
  .\scripts\import-part.ps1 -Source C:\Users\me\Downloads\cabinet-medical-main -Check
#>
param(
    [Parameter(Mandatory)][string]$Source,
    [string]$Part,
    [string]$Dest = (Split-Path $PSScriptRoot -Parent),
    [switch]$List,
    [switch]$Check
)
$ErrorActionPreference = 'Stop'

# Order = suggested merge order. Paths are relative to the project root; folders are copied
# recursively, `*` patterns match files in one folder.
$Parts = [ordered]@{
    'devops-1-foundation' = @(
        '.editorconfig', '.env.example', '.gitattributes', '.gitignore', '.pre-commit-config.yaml',
        '.prettierignore', '.prettierrc.json', 'ruff.toml', 'README.md', 'CONTRIBUTING.md',
        'Makefile', 'compose.yaml',
        '.github/pull_request_template.md', '.github/CODEOWNERS', '.github/ISSUE_TEMPLATE',
        '.github/workflows/.gitkeep',
        'scripts/check_commit_msg.py', 'scripts/init-env.sh', 'scripts/import-part.ps1',
        'scripts/github-setup.ps1',
        'docs/cahier-des-charges.md', 'docs/DECISIONS.md', 'docs/adr'
    )
    'devops-2' = @(
        'infra',
        'backend/Dockerfile', 'backend/.dockerignore', 'backend/docker-entrypoint.sh',
        'ai-service/Dockerfile', 'ai-service/.dockerignore',
        'frontend/Dockerfile', 'frontend/.dockerignore',
        'scripts/backup-lib.sh', 'scripts/backup.sh', 'scripts/restore.sh', 'scripts/test-db.sh',
        'docs/backup-restore.md', 'docs/guide-installation.md', 'docs/reports/restore-check.md'
    )
    'backend-1' = @(
        'backend/manage.py', 'backend/conftest.py', 'backend/pyproject.toml',
        'backend/requirements.txt', 'backend/requirements-dev.txt',
        'backend/config', 'backend/common', 'backend/tests_support', 'backend/accounts',
        'backend/audit', 'backend/settings_app', 'backend/patients', 'backend/records',
        'docs/uml'
    )
    'backend-2' = @(
        'backend/scheduling', 'backend/consultations', 'backend/prescriptions',
        'backend/documents', 'backend/billing', 'backend/dashboards',
        'backend/openapi.yaml', 'scripts/check-api-drift.sh'
    )
    'ai-1' = @(
        'ai-service/app', 'ai-service/tests', 'ai-service/prompts', 'ai-service/pyproject.toml',
        'ai-service/requirements.txt', 'ai-service/requirements-dev.txt',
        'ai-service/requirements-cuda.txt'
    )
    'ai-2' = @(
        'ai-service/eval', 'backend/ai_gateway', 'backend/predictions',
        'docs/reports/eval-*', 'docs/reports/evaluation-ia.md',
        'docs/reports/dictation-timing.md', 'docs/reports/prevision-absences.md'
    )
    'frontend-1' = @(
        'frontend/.postcssrc.json', 'frontend/angular.json', 'frontend/eslint.config.js',
        'frontend/ng-openapi-gen.json', 'frontend/package.json', 'frontend/package-lock.json',
        'frontend/proxy.conf.json', 'frontend/tsconfig.json', 'frontend/tsconfig.app.json',
        'frontend/tsconfig.spec.json', 'frontend/vitest.config.ts',
        'frontend/public', 'frontend/scripts',
        'frontend/src/index.html', 'frontend/src/main.ts', 'frontend/src/styles.css',
        'frontend/src/styles', 'frontend/src/assets',
        'frontend/src/app/app.ts', 'frontend/src/app/app.config.ts',
        'frontend/src/app/app.routes.ts', 'frontend/src/app/app.routes.spec.ts',
        'frontend/src/app/app.spec.ts',
        'frontend/src/app/core', 'frontend/src/app/shell', 'frontend/src/app/i18n',
        'frontend/src/app/testing', 'frontend/src/app/design-system',
        'docs/ui-identity.md', 'docs/mockups'
    )
    'frontend-2' = @(
        'frontend/src/app/ui', 'frontend/src/app/apps'
    )
    'qa' = @(
        'e2e', 'scripts/traceability.py', 'scripts/perf.sh',
        'docs/reports/.gitkeep', 'docs/reports/anomalies.md', 'docs/reports/asvs-l1.md',
        'docs/reports/perf-k6.json', 'docs/reports/perf-lighthouse.json',
        'docs/reports/performance.md', 'docs/reports/rapport-recette.md',
        'docs/reports/tracabilite.md', 'docs/guide-utilisateur.md', 'docs/guide'
    )
    'devops-1-ci' = @(
        '.github/workflows/ci.yml', '.github/dependabot.yml',
        'scripts/check-fast.sh', 'scripts/check-stamp.sh', 'scripts/check-task.sh'
    )
}

# Never copied: local tool folders, build outputs, secrets (also in .gitignore).
$ExcludeDirs = @('.git', 'node_modules', '.venv', 'venv', '__pycache__', '.angular', 'dist',
    'coverage', '.mypy_cache', '.pytest_cache', '.ruff_cache', 'test-results',
    'playwright-report', '.lighthouseci', 'backups', 'cabinet-medical-main')
$ExcludeFiles = @('.env', '*.pem', '*.key', '*.crt', '*.pyc', '.make-*.ok', '.make-check.pending',
    '.coverage', '*.webm', '*.wav', '*.ogg', '*.m4a', '*.mp4', '*.gpg', '*.dump')
# Folders whose content is gitignored output, matched as full relative prefixes.
$ExcludePrefixes = @('ai-service/eval/out/', 'e2e/perf/out/', 'infra/certs/')

$Source = (Resolve-Path $Source).Path.TrimEnd('\')

function ConvertTo-Rel([string]$full) { $full.Substring($Source.Length + 1).Replace('\', '/') }

function Test-Kept([string]$rel) {
    $segments = $rel.Split('/')
    if ($segments.Length -gt 1) {
        foreach ($s in $segments[0..($segments.Length - 2)]) { if ($ExcludeDirs -contains $s) { return $false } }
    }
    foreach ($p in $ExcludeFiles) { if ($segments[-1] -like $p) { return $false } }
    foreach ($p in $ExcludePrefixes) { if ($rel.StartsWith($p) -and $rel -ne 'infra/certs/.gitkeep') { return $false } }
    return $true
}

function Get-PartFiles([string[]]$paths) {
    foreach ($p in $paths) {
        $full = Join-Path $Source $p
        if ($p.Contains('*')) {
            Get-ChildItem -Path $full -File -Force | ForEach-Object { ConvertTo-Rel $_.FullName }
        } elseif (Test-Path $full -PathType Leaf) {
            $p
        } elseif (Test-Path $full -PathType Container) {
            Get-ChildItem -Path $full -Recurse -File -Force | ForEach-Object { ConvertTo-Rel $_.FullName }
        } else {
            Write-Warning "Not found in the source: $p"
        }
    }
}

if ($List) {
    $i = 1
    foreach ($name in $Parts.Keys) {
        $n = @(Get-PartFiles $Parts[$name] | Where-Object { Test-Kept $_ }).Count
        '{0,2}. {1,-22} {2,5} files' -f $i, $name, $n
        $i++
    }
    return
}

if ($Check) {
    $owner = @{}
    $problems = 0
    foreach ($name in $Parts.Keys) {
        foreach ($rel in (Get-PartFiles $Parts[$name] | Where-Object { Test-Kept $_ })) {
            if ($owner.ContainsKey($rel)) {
                Write-Host "IN TWO PARTS  $rel ($($owner[$rel]), $name)" -ForegroundColor Red
                $problems++
            } else { $owner[$rel] = $name }
        }
    }
    $all = Get-ChildItem -Path $Source -Recurse -File -Force |
        ForEach-Object { ConvertTo-Rel $_.FullName } | Where-Object { Test-Kept $_ }
    foreach ($rel in $all) {
        if (-not $owner.ContainsKey($rel)) { Write-Host "NO OWNER      $rel" -ForegroundColor Yellow; $problems++ }
    }
    "{0} files checked, {1} in parts, {2} problem(s)" -f @($all).Count, $owner.Count, $problems
    if ($problems) { exit 1 } else { return }
}

if (-not $Part) { throw 'Give -Part <name> (see -List), or -Check.' }
if (-not $Parts.Contains($Part)) { throw "Unknown part '$Part'. Parts: $($Parts.Keys -join ', ')" }
$Dest = (Resolve-Path $Dest).Path.TrimEnd('\')
if ($Dest -eq $Source) { throw '-Dest must be your git clone, not the source folder.' }
if (-not (Test-Path (Join-Path $Dest '.git'))) { throw "$Dest is not a git clone (no .git folder)." }

$count = 0
foreach ($rel in (Get-PartFiles $Parts[$Part] | Where-Object { Test-Kept $_ })) {
    $target = Join-Path $Dest $rel
    New-Item -ItemType Directory -Force -Path (Split-Path $target -Parent) | Out-Null
    Copy-Item -LiteralPath (Join-Path $Source $rel) -Destination $target -Force
    $count++
}
Write-Host "$count files of '$Part' copied into $Dest" -ForegroundColor Green
Write-Host 'Next: git status, then git add -A, git commit, git push (see the push plan).'
