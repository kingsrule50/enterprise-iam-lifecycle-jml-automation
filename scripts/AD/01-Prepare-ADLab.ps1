<#
.SYNOPSIS  Creates the JML-Lab OU tree and the two department security groups.
.NOTES     Run once. Stops if any object already exists (never overwrites).
#>
. "$PSScriptRoot\JML-AD-Common.ps1"

if (Get-ADOrganizationalUnit -LDAPFilter '(ou=JML-Lab)' -SearchBase $BaseDN -SearchScope OneLevel) {
    throw 'JML-Lab already exists. Inspect before reusing. STOP.'
}
New-ADOrganizationalUnit -Name 'JML-Lab' -Path $BaseDN -ProtectedFromAccidentalDeletion $true
foreach ($Name in 'Finance','IT','Disabled-Users') {
    New-ADOrganizationalUnit -Name $Name -Path $LabOU -ProtectedFromAccidentalDeletion $true
}

foreach ($GroupName in $FinanceGroup, $ITGroup) {
    if (Get-ADGroup -Filter "Name -eq '$GroupName'") { throw "Group already exists: $GroupName. STOP." }
    New-ADGroup -Name $GroupName -SamAccountName $GroupName -GroupScope Global -GroupCategory Security `
        -Path $LabOU -Description 'Dedicated JML lab department access'
}

Get-ADOrganizationalUnit -Filter * -SearchBase $LabOU | Select-Object Name, DistinguishedName
Get-ADGroup -Filter "Name -like 'SG-JML-LAB-*'" | Select-Object Name, GroupScope, GroupCategory
