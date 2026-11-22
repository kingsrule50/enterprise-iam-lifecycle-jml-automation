<#
.SYNOPSIS
    Shared connection, safety checks and evidence helper for the Entra side of the JML lab.
.DESCRIPTION
    Dot-source at the start of every Graph session (PowerShell 7):   . .\JML-Entra-Common.ps1
    - Imports Microsoft Graph modules pinned to 2.41.0 (avoids assembly version clashes).
    - Prompts for the approved tenant GUID once per session, connects with four delegated scopes,
      and FAILS CLOSED if there is no context or the tenant does not match.
    - Re-resolves the lab groups and test user by name/UPN, so later scripts never depend on
      variables from a closed window.
#>
$ErrorActionPreference = 'Stop'

$GraphVersion = '2.41.0'
foreach ($M in 'Microsoft.Graph.Authentication','Microsoft.Graph.Users','Microsoft.Graph.Users.Actions','Microsoft.Graph.Groups') {
    if (-not (Get-Module -Name $M | Where-Object Version -eq $GraphVersion)) {
        Import-Module $M -RequiredVersion $GraphVersion
    }
}

$CloudDomain  = 'm365.kingsruleusa.com'
$CloudUPN     = "jml.jellis@$CloudDomain"
$LabGroups    = @('SG-JML-LAB-Cloud-Finance','SG-JML-LAB-Cloud-IT')
$EvidenceDir  = 'C:\JML-Lab\Evidence'
$Scopes       = @('User.ReadWrite.All','Group.ReadWrite.All','User.RevokeSessions.All','Domain.Read.All')

if (-not $global:ExpectedTenantId) {
    $global:ExpectedTenantId = Read-Host 'Enter approved tenant GUID'
}
if ($global:ExpectedTenantId -notmatch '^[0-9a-fA-F-]{36}$') { throw 'Tenant GUID not valid. STOP.' }

function Assert-JMLTenant {
    $ctx = Get-MgContext
    if (-not $ctx -or $ctx.TenantId -ne $global:ExpectedTenantId) { throw 'Wrong tenant or not connected. STOP.' }
}

function Assert-JMLTicket {
    param([Parameter(Mandatory)][string]$RequestId)
    if ($RequestId -notmatch '^RITM\d{7}$') { throw "No valid approved ticket ('$RequestId'). STOP." }
}

$ctx = Get-MgContext
if (-not $ctx -or $ctx.TenantId -ne $global:ExpectedTenantId) {
    Connect-MgGraph -TenantId $global:ExpectedTenantId -Scopes $Scopes -ContextScope Process -NoWelcome
}
Assert-JMLTenant

# Re-resolve lab objects (groups may not exist yet before 01-Prepare-EntraGroups.ps1)
$CloudFinance = Get-MgGroup -Filter "displayName eq '$($LabGroups[0])'"
$CloudIT      = Get-MgGroup -Filter "displayName eq '$($LabGroups[1])'"
$CloudUser    = Get-MgUser -Filter "userPrincipalName eq '$CloudUPN'" -Property Id,UserPrincipalName,Department,JobTitle,AccountEnabled,OnPremisesSyncEnabled

function Save-JMLCloudSnapshot {
    <# Appends one timestamped evidence row. OtherGroups lists entitlements NOT granted by the lab. #>
    param(
        [Parameter(Mandatory)][ValidatePattern('^RITM\d{7}$')][string]$RequestId,
        [Parameter(Mandatory)][ValidateSet('Joiner','Mover-Before','Mover-After','Leaver')][string]$Stage
    )
    New-Item -Path $EvidenceDir -ItemType Directory -Force | Out-Null
    $U = Get-MgUser -UserId $CloudUPN -Property Id,UserPrincipalName,AccountEnabled,Department,JobTitle
    $G = @(Get-MgUserMemberOfAsGroup -UserId $U.Id -All | Select-Object -ExpandProperty DisplayName)
    $Row = [PSCustomObject]@{
        TimestampUTC   = (Get-Date).ToUniversalTime().ToString('o')
        RequestID      = $RequestId
        Stage          = $Stage
        Identity       = $U.UserPrincipalName
        Department     = $U.Department
        JobTitle       = $U.JobTitle
        AccountEnabled = $U.AccountEnabled
        FinanceAccess  = ($LabGroups[0] -in $G)
        ITAccess       = ($LabGroups[1] -in $G)
        OtherGroups    = (($G | Where-Object { $_ -notin $LabGroups }) -join ';')
    }
    $Row | Export-Csv "$EvidenceDir\Entra-JML-Evidence.csv" -Append   # PS7: type info excluded by default
    $Row | Format-List
}

function Test-JMLCloudAccess {
    $Fin = @(Get-MgGroupMember -GroupId $CloudFinance.Id -All | Select-Object -ExpandProperty Id)
    $IT  = @(Get-MgGroupMember -GroupId $CloudIT.Id -All | Select-Object -ExpandProperty Id)
    $U   = Get-MgUser -UserId $CloudUser.Id -Property UserPrincipalName,Department,JobTitle,AccountEnabled
    [PSCustomObject]@{
        User           = $U.UserPrincipalName
        Department     = $U.Department
        JobTitle       = $U.JobTitle
        AccountEnabled = $U.AccountEnabled
        FinanceAccess  = ($CloudUser.Id -in $Fin)
        ITAccess       = ($CloudUser.Id -in $IT)
    } | Format-List
}

Write-Host "JML Entra session ready: $((Get-MgContext).Account) | test UPN $CloudUPN | user exists: $([bool]$CloudUser)" -ForegroundColor Cyan
