<#
.SYNOPSIS  Verifies the pilot UPN domain and creates the two cloud lab security groups.
.NOTES     Run once. Stops if a group already exists.
#>
. "$PSScriptRoot\JML-Entra-Common.ps1"

$DomainCheck = Invoke-MgGraphRequest -Method GET -Uri 'https://graph.microsoft.com/v1.0/domains'
$Verified = @($DomainCheck.value | Where-Object { $_.id -eq $CloudDomain -and $_.isVerified -eq $true })
if ($Verified.Count -ne 1) { throw "Cloud domain $CloudDomain is not verified. STOP." }

foreach ($Name in $LabGroups) {
    if (@(Get-MgGroup -Filter "displayName eq '$Name'").Count -gt 0) { throw "Group already exists: $Name. STOP." }
}
New-MgGroup -DisplayName $LabGroups[0] -MailEnabled:$false -MailNickname 'jmlcloudfinance' `
    -SecurityEnabled:$true -Description 'Dedicated JML Finance test group' | Out-Null
New-MgGroup -DisplayName $LabGroups[1] -MailEnabled:$false -MailNickname 'jmlcloudit' `
    -SecurityEnabled:$true -Description 'Dedicated JML IT test group' | Out-Null

Get-MgGroup -Filter "startswith(displayName,'SG-JML-LAB-Cloud')" | Select-Object DisplayName, SecurityEnabled, MailEnabled
