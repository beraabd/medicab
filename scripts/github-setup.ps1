<#
.SYNOPSIS
  GitHub repository settings as code: merge rules, labels, collaborators, protection of main.

.DESCRIPTION
  Requires the GitHub CLI, logged in as the repository owner:
    winget install GitHub.cli ; gh auth login
  Every step can be re-run safely (it updates what already exists).

  Steps:
    settings       squash merge only, PR title as commit title, delete merged branches
    labels         area and workflow labels
    collaborators  invite the members given with -Collaborators (write access)
    protect        ruleset on main: PR + 1 approval, no force-push, no deletion
    require-ci     same ruleset + the 6 CI jobs must be green (run once ci.yml is merged)

.EXAMPLE
  .\scripts\github-setup.ps1 -Repo abdellah/medicab -Step settings,labels
  .\scripts\github-setup.ps1 -Repo abdellah/medicab -Step collaborators -Collaborators user1,user2
  .\scripts\github-setup.ps1 -Repo abdellah/medicab -Step protect
  .\scripts\github-setup.ps1 -Repo abdellah/medicab -Step require-ci
#>
param(
    [Parameter(Mandatory)][string]$Repo,
    [Parameter(Mandatory)][ValidateSet('settings', 'labels', 'collaborators', 'protect', 'require-ci')]
    [string[]]$Step,
    [string[]]$Collaborators = @()
)
$ErrorActionPreference = 'Stop'
$OutputEncoding = New-Object System.Text.UTF8Encoding $false   # accents in JSON sent to gh

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'GitHub CLI missing: winget install GitHub.cli, then gh auth login' }

# The CI job names (`name:` in .github/workflows/ci.yml) = the required status checks.
$CiChecks = @('Lint, format, types', 'Tests and coverage', 'API client drift', 'Security scans',
    'Docker build', 'Stack + Playwright smoke')

function Invoke-Gh([string]$Method, [string]$Path, $Body) {
    $json = $Body | ConvertTo-Json -Depth 10 -Compress
    $out = $json | gh api -X $Method $Path --input - 2>&1
    if ($LASTEXITCODE -ne 0) {
        if ("$out" -match 'Upgrade to GitHub Pro|make this repository public') {
            throw "GitHub refuses branch protection on a free PRIVATE repo. Make the repo public, or get GitHub Pro for free with the GitHub Student Developer Pack (education.github.com)."
        }
        throw "gh api $Method $Path failed: $out"
    }
    $out
}

function Set-MainRuleset([bool]$WithCi) {
    $rules = @(
        @{ type = 'deletion' },
        @{ type = 'non_fast_forward' },
        @{ type = 'pull_request'; parameters = @{
                required_approving_review_count   = 1
                dismiss_stale_reviews_on_push     = $true
                require_code_owner_review         = $false
                require_last_push_approval        = $true
                required_review_thread_resolution = $true
                allowed_merge_methods             = @('squash')
            }
        }
    )
    if ($WithCi) {
        $rules += @{ type = 'required_status_checks'; parameters = @{
                strict_required_status_checks_policy = $false
                required_status_checks               = @($CiChecks | ForEach-Object { @{ context = $_ } })
            }
        }
    }
    $body = @{
        name        = 'protect-main'
        target      = 'branch'
        enforcement = 'active'
        conditions  = @{ ref_name = @{ include = @('~DEFAULT_BRANCH'); exclude = @() } }
        rules       = $rules
    }
    $existing = @(gh api "repos/$Repo/rulesets" | ConvertFrom-Json) | Where-Object { $_.name -eq 'protect-main' }
    if ($existing) {
        Invoke-Gh PUT "repos/$Repo/rulesets/$($existing[0].id)" $body | Out-Null
        Write-Host "Ruleset protect-main updated (CI required: $WithCi)" -ForegroundColor Green
    } else {
        Invoke-Gh POST "repos/$Repo/rulesets" $body | Out-Null
        Write-Host "Ruleset protect-main created (CI required: $WithCi)" -ForegroundColor Green
    }
}

foreach ($s in $Step) {
    switch ($s) {
        'settings' {
            Invoke-Gh PATCH "repos/$Repo" @{
                allow_squash_merge          = $true
                allow_merge_commit          = $false
                allow_rebase_merge          = $false
                squash_merge_commit_title   = 'PR_TITLE'
                squash_merge_commit_message = 'PR_BODY'
                delete_branch_on_merge      = $true
                allow_update_branch         = $true
                has_wiki                    = $false
            } | Out-Null
            Write-Host 'Settings: squash merge only, branches deleted after merge' -ForegroundColor Green
        }
        'labels' {
            $labels = @(
                @('backend', '1d76db', 'Django API'),
                @('frontend', 'e99695', 'Angular'),
                @('ai', '5319e7', 'Service IA, passerelle, prévision'),
                @('devops', '0e8a16', 'Docker, CI, infra, scripts'),
                @('qa', 'fbca04', 'Tests e2e, recette, rapports'),
                @('dependencies', '0366d6', 'Mise à jour de dépendances'),
                @('blocked', 'b60205', 'Bloqué par autre chose'),
                @('import', 'c5def5', 'Import initial du code')
            )
            foreach ($l in $labels) {
                gh label create $l[0] --color $l[1] --description $l[2] --force -R $Repo | Out-Null
                if ($LASTEXITCODE -ne 0) { throw "label $($l[0]) failed" }
            }
            Write-Host "Labels: $($labels.Count) created/updated" -ForegroundColor Green
        }
        'collaborators' {
            if (-not $Collaborators) { throw 'Give -Collaborators user1,user2,...' }
            foreach ($u in $Collaborators) {
                Invoke-Gh PUT "repos/$Repo/collaborators/$u" @{ permission = 'push' } | Out-Null
                Write-Host "Invitation sent to $u (they must accept it by e-mail or on github.com)" -ForegroundColor Green
            }
        }
        'protect' { Set-MainRuleset $false }
        'require-ci' { Set-MainRuleset $true }
    }
}
