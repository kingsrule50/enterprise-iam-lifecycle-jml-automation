<#
.SYNOPSIS  JML Leaver (Entra): disable, revoke sessions, remove ONLY the lab-owned groups.
.NOTES     Revoke-MgUserSignInSession invalidates refresh tokens; already-issued access tokens may stay
           valid until expiry. Disable first, revoke second.
.EXAMPLE   .\04-Leaver-Entra.ps1 -RequestId RITM0010003
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-Entra-Common.ps1"
Assert-JMLTicket -RequestId $RequestId
Assert-JMLTenant

$Target = Get-MgUser -UserId $CloudUser.Id -Property Id,UserPrincipalName,AccountEnabled,OnPremisesSyncEnabled
if ($Target.UserPrincipalName -ne $CloudUPN)    { throw 'Wrong user. STOP.' }
if ($Target.OnPremisesSyncEnabled -eq $true)    { throw 'Synchronized user - change at source. STOP.' }
if ($Target.UserPrincipalName -notlike 'jml.*') { throw 'Not a lab test user. STOP.' }

Update-MgUser -UserId $Target.Id -AccountEnabled:$false
$Revoked = Revoke-MgUserSignInSession -UserId $Target.Id
"Session revocation returned: $($Revoked.Value) at $((Get-Date).ToUniversalTime().ToString('o')) UTC"

$ExpectedGroupMap = @{ ($CloudFinance.Id) = $LabGroups[0]; ($CloudIT.Id) = $LabGroups[1] }
foreach ($GroupId in $ExpectedGroupMap.Keys) {
    $Group = Get-MgGroup -GroupId $GroupId
    if ($Group.DisplayName -ne $ExpectedGroupMap[$GroupId]) { throw 'Group mismatch. STOP.' }
    $Members = @(Get-MgGroupMember -GroupId $GroupId -All | Select-Object -ExpandProperty Id)
    if ($Target.Id -in $Members) {
        Remove-MgGroupMemberByRef -GroupId $GroupId -DirectoryObjectId $Target.Id
        "Removed from $($Group.DisplayName)"
    }
}
Start-Sleep -Seconds 10
Test-JMLCloudAccess                      # expected AccountEnabled False, FinanceAccess False, ITAccess False
Save-JMLCloudSnapshot -RequestId $RequestId -Stage Leaver
Write-Host 'Next: prove the blocked sign-in (InPrivate sign-in -> AADSTS50057) and capture the Entra sign-in log.' -ForegroundColor Yellow
