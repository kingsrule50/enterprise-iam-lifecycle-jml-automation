# Troubleshooting and Lessons Learned

| Symptom | Cause | Fix |
| --- | --- | --- |
| `Import-Module: Could not load file or assembly 'Microsoft.Graph.Authentication.Loader'… A different copy … is already loaded` | Installing one Graph module pulled in `Microsoft.Graph.Authentication` **2.41.2** next to the existing **2.41.0**, and two versions can't load in one session. | Closed the session. Imported every Graph module with `-RequiredVersion 2.41.0` in a fresh PowerShell 7 window. The common script now pins the version. |
| `Connect-MgGraph: Invalid tenant id provided` right after pasting a block | A multi-line paste fed an **empty answer** into `Read-Host`. | Ran prompt lines on their own, and checked `$ExpectedTenantId.Length` equals 36. The tenant check correctly stopped the run (T03). |
| `Ticket gate OK | Tenant OK` printed, but `Get-MgContext` wasn't recognised | The command ran in the **AD window** (no Graph modules). The check couldn't run, and the next line still printed "OK". | Changed to **fail closed**: `if (-not $ctx -or $ctx.TenantId -ne $ExpectedTenantId) { throw }`. Titled each console window. |
| Helper function "not recognised" in one console | It was defined in the other console. Functions and variables don't cross sessions. | Re-paste or dot-source the common script in each window. `JML-Entra-Common.ps1` re-resolves objects by name or UPN. |
| `WARNING: Parameter 'NoTypeInformation' is obsolete` | PowerShell 7 already excludes type information. | Harmless. The PS7 helper drops the switch, and the AD helper keeps it for Windows PowerShell 5.1. |
| Portal showed 1 group, evidence row showed 2 | The org-wide membership was processed **asynchronously**, after the portal view. | Trust timestamped evidence, re-query, and don't rely on a single portal glance. |
| Two sign-in failures: 50126, then 50057 | The first attempt used a wrong password. The second used the correct password on a disabled account. | Expected. Entra checks the credentials before it reports that an account is disabled. |
| ServiceNow list didn't show the closed RITMs | The list filter included `Active = true`. | Filtered on `Active = false` and the item name. |
| Old ServiceNow PDI was gone | PDIs are reclaimed after inactivity. | Requested a new instance and rebuilt the catalog item (it's documented in `servicenow-setup.md` for this reason). |
