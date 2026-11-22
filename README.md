# Enterprise IAM Lifecycle: Joiner · Mover · Leaver (JML)

**Lab 1 of 2 · Hands-on JML operations across Active Directory, Microsoft Entra ID, Microsoft Graph PowerShell and ServiceNow**
Lab 2 (planned): request-driven JML automation with `-WhatIf`, ticket gating, logging and Pester tests.

![PowerShell](https://img.shields.io/badge/PowerShell-7.x%20%7C%205.1-5391FE?logo=powershell&logoColor=white)
![Entra ID](https://img.shields.io/badge/Microsoft%20Entra%20ID-Identity-0078D4?logo=microsoft&logoColor=white)
![Active Directory](https://img.shields.io/badge/Active%20Directory-Windows%20Server%202025-0078D4?logo=windows&logoColor=white)
![Microsoft Graph](https://img.shields.io/badge/Microsoft%20Graph-SDK%202.41.0-0078D4?logo=microsoft&logoColor=white)
![ServiceNow](https://img.shields.io/badge/ServiceNow-ITSM-62D84E?logo=servicenow&logoColor=white)

---

## Executive Summary

In this project I took one fictitious employee, **Jordan Ellis**, through the full identity lifecycle: hired into Finance, transferred to IT, and then offboarded. Every stage started from an approved **ServiceNow** request. I carried out each change with **PowerShell** in both **on-premises Active Directory** and **Microsoft Entra ID**, and I validated least privilege after every step. I also saved timestamped evidence rows for each stage and closed every ticket with a full audit trail.

The lab proved the controls worked: the leaver's sign-in was blocked with Entra error **AADSTS50057**. It also surfaced two **access risks that came from outside the JML request**. They are the kind of findings an access review exists to catch (see [Findings](#findings)):

1. A tenant-wide feature automatically added the new user to the **org-wide Microsoft 365 group**.
2. Changing the user's **Department** silently added him to an **ownerless dynamic security group**, and he **stayed in it after being disabled**.

---

## The Problem This Lab Solves

Most access problems are lifecycle problems:

- **Joiners** get more access than their role needs, or access granted before anyone approved it.
- **Movers** keep their old access. Over several transfers this becomes *privilege creep*.
- **Leavers** keep working accounts, active sessions or group memberships after they leave.
- **Auditors** ask "who approved this, when was it done, and what did the user have before and after?", and the answer is scattered or missing.

I built this lab to show a repeatable, auditable process that answers all four: **approve → fulfil → validate → evidence → close**, the same in both directories.

---

## Architecture and Workflow

```mermaid
flowchart LR
    subgraph ITSM[ServiceNow PDI]
        CI[Catalog item:<br/>JML Access Request] --> RITM[RITM + simulated approval]
        RITM --> NOTES[Fulfilment notes<br/>+ findings]
        NOTES --> CLOSE[Tasks closed<br/>RITM Closed Complete]
    end
    subgraph OPS[Operator workstation]
        GATE{Ticket gate<br/>RITM required}
    end
    subgraph ONPREM[Hyper-V lab]
        DC01[(DC01<br/>AD DS + DNS)]
    end
    subgraph CLOUD[Microsoft Entra ID - shared dev tenant]
        ENTRA[(Cloud-only test user<br/>+ lab security groups)]
    end
    RITM --> GATE
    GATE -->|ActiveDirectory module| DC01
    GATE -->|Microsoft Graph PowerShell| ENTRA
    DC01 --> EV[Evidence CSVs<br/>timestamped per stage]
    ENTRA --> EV
    EV --> NOTES
```

**Scope boundary:** the AD account and the Entra account are administered **independently**. Directory synchronization (Entra Connect) and automated ServiceNow fulfilment are **not** implemented. This is a lab simulation using test identities only.

---

## Technology

| Area | What I used |
| --- | --- |
| On-premises identity | Windows Server 2025 domain controller (DC01) in Hyper-V, AD DS, DNS, ActiveDirectory PowerShell module |
| Cloud identity | Microsoft Entra ID (shared Microsoft 365 developer tenant, dedicated pilot domain) |
| Automation | PowerShell 7 (Graph), Windows PowerShell 5.1 (AD), Microsoft Graph PowerShell SDK **pinned to 2.41.0** |
| ITSM | ServiceNow Personal Developer Instance: custom catalog item, RITMs, catalog tasks, work notes |
| Evidence | Per-stage snapshot functions writing timestamped CSV rows; Entra sign-in logs |

---

## Lab Design

| Item | Value |
| --- | --- |
| Employee | Jordan Ellis (fictitious) |
| AD account | `jml.jellis` · description tag `JML-LAB-TEST-ACCOUNT` |
| Cloud account | `jml.jellis@m365.kingsruleusa.com` (cloud-only, **no licence**) |
| AD structure | `OU=JML-Lab` → `Finance`, `IT`, `Disabled-Users` (protected from accidental deletion) |
| AD groups | `SG-JML-LAB-Finance`, `SG-JML-LAB-IT` |
| Entra groups | `SG-JML-LAB-Cloud-Finance`, `SG-JML-LAB-Cloud-IT` |
| Tickets | RITM0010001 (Joiner) · RITM0010002 (Mover) · RITM0010003 (Leaver) |

**Safety rules I followed in the shared tenant:**

- I used uniquely prefixed test objects only.
- I confirmed the tenant and the exact target identity before every write.
- I never changed tenant-wide settings.
- I never removed groups I don't own.
- Every write sat behind a **ticket gate**: no valid `RITM#######`, no change.

---

# Implementation

## 1. Prepare Active Directory

I verified DC01 and the domain, then created a dedicated OU tree and two department security groups. I set the OUs as protected from accidental deletion, and cleanup removes that protection deliberately.

![JML-Lab OU structure](screenshots/01-ad-lab-ou-structure.png)

## 2. Prepare Entra ID and the evidence helpers

I connected to Microsoft Graph with the four delegated scopes the lab needs and confirmed the tenant ID matched the approved tenant. I also checked that the pilot UPN domain was verified, then created the two cloud security groups.

![Entra JML security groups](screenshots/02-entra-jml-security-groups.png)

I then loaded two helper functions, `Save-JMLADSnapshot` and `Save-JMLCloudSnapshot`. Each one appends **one timestamped row per stage**: identity, department, title, enabled state, Finance and IT access, and any **other groups** found. That last column is what caught both findings.

## 3. ServiceNow request intake

I built a **JML Access Request** catalog item with six variables: Request type (Joiner, Mover or Leaver), Employee, Department, Access to add, Access to remove and Business reason. Each stage was submitted as its own request. Before any account change, I recorded a **simulated approval** in the RITM work notes.

---

## 4. Joiner: new Finance Analyst (RITM0010001)

**AD:** I created `jml.jellis` in the Finance OU, enabled, with *change password at logon*, and added it to `SG-JML-LAB-Finance` only.

![AD joiner account and Finance membership](screenshots/03-joiner-ad-account-created.png)

**Entra:** I created the cloud-only user with a prompted password, which is cleared from memory in a `finally` block, set *force change at next sign-in*, and added the user to `SG-JML-LAB-Cloud-Finance` only. I assigned no licence.

![Entra joiner user](screenshots/04-joiner-entra-user.png)
![Finance entitlement verification](screenshots/05-joiner-finance-membership.png)

**Validation:** FinanceAccess = True and ITAccess = False in both directories. A first sign-in to My Apps forced a password change.

> **Finding 1 surfaced here.** The cloud evidence row listed an extra group: the tenant's **org-wide Microsoft 365 group**. See [Findings](#findings).

---

## 5. Mover: Finance → IT Support Analyst (RITM0010002)

I saved a **Mover-Before** snapshot first. Then I **removed Finance access before granting IT access**, so the user never held both. I updated the department and title and moved the AD account to the IT OU.

![AD least-privilege transfer](screenshots/06-mover-ad-access-validation.png)
![Entra least-privilege transfer](screenshots/07-mover-entra-least-privilege.png)
![Entra job information after transfer](screenshots/07b-mover-entra-job-info.png)

**Validation:** FinanceAccess = False, ITAccess = True, LocatedInITOU = True, account still active.

> **Finding 2 surfaced here.** The **Mover-After** row showed a new group nobody had granted: `LAB-Dynamic-IT-Users`. See [Findings](#findings).

---

## 6. Leaver: secure offboarding (RITM0010003)

**Entra (done first, because it's internet-facing):**

1. I confirmed the ticket, the tenant, the exact UPN, that the account was cloud-only and that it was a lab account.
2. I disabled the account.
3. I **revoked sign-in sessions**.
4. I removed the lab groups only, checking each group's name against its ID before removal.

![Entra leaver restrictions](screenshots/08-leaver-entra-access-revoked.png)

**Test T08, blocked sign-in:** a post-offboarding sign-in attempt was refused. Entra's sign-in log recorded **error 50057, "The user account is disabled."** The log shows an earlier 50126 (wrong password) followed by 50057 (correct password, account disabled). In other words, Entra checks the credentials before it reports that the account is disabled.

![Blocked sign-in in Entra sign-in logs](screenshots/08b-leaver-signin-blocked.png)

**AD:**

1. I checked the account's tag and name.
2. I disabled the account and **reset the password to a random 32-character value**.
3. I removed the department groups.
4. I moved the account to `Disabled-Users` and tagged the description `OFFBOARDED`.

![AD account disabled in Disabled-Users OU](screenshots/09-leaver-ad-disabled.png)

> **A note on session revocation:** `Revoke-MgUserSignInSession` invalidates **refresh tokens**. Access tokens that were already issued can stay valid until they expire. That's why I disable the account *first* and revoke *second*, and why I don't claim instant, universal session termination.

---

## 7. Audit trail

Each RITM carries the request, the simulated approval, fulfilment notes with validation results and findings, closed catalog tasks, and **Closed Complete**.

![Leaver RITM with request variables](screenshots/10a-servicenow-leaver-ritm.png)
![ServiceNow JML audit trail](screenshots/10-servicenow-jml-audit-trail.png)
![All three JML tickets closed](screenshots/10b-servicenow-jml-tickets.png)

---

## Validation Results

| Stage | AD | Entra | Evidence |
| --- | --- | --- | --- |
| Joiner | Enabled · Finance only · Finance OU | Enabled · Finance only · forced password change worked | Joiner rows |
| Mover | IT only · IT OU · Finance removed first | IT only · Finance removed first | Mover-Before / Mover-After rows |
| Leaver | Disabled · password scrambled · Disabled-Users OU · lab groups removed | Disabled · sessions revoked · lab groups removed · **sign-in blocked (50057)** | Leaver rows |

Full test-case results (T01–T10): [docs/validation-results.md](docs/validation-results.md)

---

## Findings

| # | Finding | Detected | Risk | Recommendation |
| --- | --- | --- | --- | --- |
| 1 | A new user is **automatically added to the tenant's org-wide Microsoft 365 group** (Unified, mail-enabled, no dynamic rule: Teams org-wide team behaviour). The membership **remains after the account is disabled**. | Joiner snapshot (`OtherGroups`) | Low in this lab (unlicensed user). In a licensed tenant, every joiner gets the org-wide team's chat and files on day 1. | Treat org-wide teams as a known baseline entitlement. Confirm leaver handling (removal happens at deletion, not at disable). |
| 2 | Changing **Department to IT** auto-added the user to **`LAB-Dynamic-IT-Users`**, a **dynamic security group** (rule `user.department -eq "IT"`) with **no owner**. The membership **remains after the account is disabled**, because the rule never checks `accountEnabled`. | Mover-After snapshot (`OtherGroups`) | Medium: an attribute change granted security-group access that wasn't in the request. A disabled leaver keeps it, so re-enabling the account restores the access instantly. | Add `(user.accountEnabled -eq true)` to dynamic rules, or clear Department on leavers. Assign an owner. Add dynamic groups to mover checklists and access reviews. |

Neither group was removed manually. The first isn't owned by the lab, and the second is rule-based, so manual removal isn't possible. Details: [docs/findings.md](docs/findings.md)

---

## What I Learned (Troubleshooting)

- **Graph module version clash:** a newer `Microsoft.Graph.Authentication` (2.41.2) loaded next to 2.41.0 broke `Import-Module`. I fixed it by pinning all modules to 2.41.0 in a fresh session.
- **Pasting `Read-Host` lines:** pasting a multi-line block fed an empty answer into the prompt. The tenant check correctly stopped everything. I now run prompts on their own line.
- **A printed "OK" isn't proof:** in one run, the tenant check couldn't execute, but the next line still printed "Tenant OK". I changed the check to **fail closed** (`if (-not $ctx -or …) { throw }`).
- **Two consoles, one operator:** I titled each window (`DC01 - AD`, `5560 - GRAPH (cloud)`) after running commands in the wrong session.

More detail: [docs/troubleshooting.md](docs/troubleshooting.md)

---

## Repository Structure

```
enterprise-iam-lifecycle-jml-automation/
├── README.md
├── docs/
│   ├── servicenow-setup.md
│   ├── jml-workflow.md
│   ├── validation-results.md
│   ├── findings.md
│   ├── troubleshooting.md
│   └── rollback-and-cleanup.md
├── scripts/
│   ├── AD/        JML-AD-Common.ps1, 01-Prepare-ADLab.ps1, 02-Joiner-AD.ps1, 03-Mover-AD.ps1, 04-Leaver-AD.ps1
│   ├── Entra/     JML-Entra-Common.ps1, 01-Prepare-EntraGroups.ps1, 02-Joiner-Entra.ps1, 03-Mover-Entra.ps1, 04-Leaver-Entra.ps1, 05-Inspect-ExtraGroups.ps1
│   └── Tools/     Redact-JMLEvidence.ps1
├── evidence/      AD-JML-Evidence.csv, Entra-JML-Evidence.csv (redacted)
└── screenshots/   01 … 10b
```

---

## Skills Demonstrated

- User lifecycle management (joiner, mover, leaver) in **Active Directory** and **Microsoft Entra ID**
- **Least privilege** and **RBAC** through department security groups, with removal before grant on transfers
- Secure offboarding: disable, session revocation, password scrambling, entitlement removal, OU quarantine
- **Microsoft Graph PowerShell** for user and group administration, with tenant and identity safety checks
- **ServiceNow** request intake: custom catalog item, approvals, fulfilment notes and closure
- **Audit evidence**: before and after snapshots with timestamps, sign-in log proof, redaction before publishing
- **Access review thinking**: finding entitlements that came from outside the request (org-wide groups, dynamic groups, ownerless groups)

---

## Why This Matters

Identity is the new perimeter, and JML is where most identity risk comes from. In this lab I didn't just make the changes. I **proved** each one: an approved ticket before every write, least-privilege checks after every change, and timestamped evidence an auditor can read. And because the checks looked at *all* of the user's group memberships, not just the groups I expected, they found two real problems: a tenant feature granting access on day 1, and an ownerless dynamic group that kept a disabled leaver inside a security group.

That's what an IAM analyst is for. Doing the work correctly matters, and so does catching the access that nobody requested.
