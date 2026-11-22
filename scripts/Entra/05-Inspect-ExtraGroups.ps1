<#
.SYNOPSIS  Read-only: explains every group the test user belongs to that the lab did NOT grant.
.DESCRIPTION
    Shows group type, dynamic rule, processing state, security/mail flags and owner count.
    Used to investigate the OtherGroups column in the evidence CSV. Makes no changes.
#>
. "$PSScriptRoot\JML-Entra-Common.ps1"
if (-not $CloudUser) { throw 'Test user not found. STOP.' }

$Extra = Get-MgUserMemberOfAsGroup -UserId $CloudUser.Id -All | Where-Object DisplayName -notin $LabGroups
foreach ($g in $Extra) {
    $Full   = Get-MgGroup -GroupId $g.Id -Property DisplayName,GroupTypes,MembershipRule,MembershipRuleProcessingState,SecurityEnabled,MailEnabled,CreatedDateTime
    $Owners = @(Get-MgGroupOwner -GroupId $g.Id -All)
    [PSCustomObject]@{
        DisplayName     = $Full.DisplayName
        GroupTypes      = ($Full.GroupTypes -join ',')
        MembershipRule  = $Full.MembershipRule
        RuleProcessing  = $Full.MembershipRuleProcessingState
        SecurityEnabled = $Full.SecurityEnabled
        MailEnabled     = $Full.MailEnabled
        OwnerCount      = $Owners.Count
        Created         = $Full.CreatedDateTime
        Assessment      = if ($Full.GroupTypes -contains 'DynamicMembership') { 'Attribute-driven (rule-based)' }
                          elseif ($Full.GroupTypes -contains 'Unified' -and -not $Full.MembershipRule) { 'M365 group (likely org-wide team)' }
                          else { 'Assigned membership - investigate who added it' }
    } | Format-List
}
