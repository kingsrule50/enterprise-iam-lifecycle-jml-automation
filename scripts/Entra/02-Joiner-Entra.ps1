<#
.SYNOPSIS  JML Joiner (Entra): creates the cloud-only Finance Analyst with Finance-only access. No licence.
.EXAMPLE   .\02-Joiner-Entra.ps1 -RequestId RITM0010001
#>
param([Parameter(Mandatory)][string]$RequestId)
. "$PSScriptRoot\JML-Entra-Common.ps1"
Assert-JMLTicket -RequestId $RequestId
Assert-JMLTenant
if ($CloudUser) { throw 'Cloud user already exists. STOP.' }

$SecurePassword = Read-Host 'Unique temporary cloud password' -AsSecureString
$CloudPassword  = ConvertFrom-SecureString -SecureString $SecurePassword -AsPlainText
try {
    $script:CloudUser = New-MgUser -DisplayName 'Jordan Ellis' -GivenName 'Jordan' -Surname 'Ellis' `
        -UserPrincipalName $CloudUPN -MailNickname 'jmljellis' `
        -Department 'Finance' -JobTitle 'Finance Analyst' -UsageLocation 'US' `
        -AccountEnabled:$true -PasswordProfile @{ Password = $CloudPassword; ForceChangePasswordNextSignIn = $true }
} finally {
    Remove-Variable CloudPassword, SecurePassword -ErrorAction SilentlyContinue
}

New-MgGroupMemberByRef -GroupId $CloudFinance.Id -BodyParameter @{
    '@odata.id' = "https://graph.microsoft.com/v1.0/directoryObjects/$($CloudUser.Id)"
}
Start-Sleep -Seconds 10
Test-JMLCloudAccess                      # expected FinanceAccess True, ITAccess False
Save-JMLCloudSnapshot -RequestId $RequestId -Stage Joiner
