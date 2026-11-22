<#
.SYNOPSIS  JML Mover (Entra): Finance -> IT. Old access removed BEFORE new access granted.
.NOTES     Watch OtherGroups in the Mover-After row: attribute changes can trigger dynamic group membership.
.EXAMPLE   .\03-Mover-Entra.ps1 -RequestId RITM0010002
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-Entra-Common.ps1"
Assert-JMLTicket -RequestId $RequestId
Assert-JMLTenant
if (-not $CloudUser) { throw 'Test user not found. STOP.' }

Save-JMLCloudSnapshot -RequestId $RequestId -Stage Mover-Before

Update-MgUser -UserId $CloudUser.Id -Department 'IT' -JobTitle 'IT Support Analyst'
Remove-MgGroupMemberByRef -GroupId $CloudFinance.Id -DirectoryObjectId $CloudUser.Id
New-MgGroupMemberByRef -GroupId $CloudIT.Id -BodyParameter @{
    '@odata.id' = "https://graph.microsoft.com/v1.0/directoryObjects/$($CloudUser.Id)"
}
Start-Sleep -Seconds 10
Test-JMLCloudAccess                      # expected FinanceAccess False, ITAccess True, AccountEnabled True
Save-JMLCloudSnapshot -RequestId $RequestId -Stage Mover-After
