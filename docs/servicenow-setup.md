# ServiceNow Setup: JML Access Request

I used a ServiceNow Personal Developer Instance (PDI) for request intake and the audit trail.

## Catalog item

**Maintain Items → New**

| Field | Value |
| --- | --- |
| Name | JML Access Request |
| Catalog | Service Catalog |
| Category | Services |
| Short description | Joiner / Mover / Leaver access request (lab simulation) |

## Variables

| Order | Question | Name | Type | Mandatory |
| --- | --- | --- | --- | --- |
| 100 | Request type | `request_type` | Select Box (Joiner / Mover / Leaver) | Yes |
| 200 | Employee | `employee` | Single Line Text | Yes |
| 300 | Department | `department` | Single Line Text | Yes |
| 400 | Access to add | `access_to_add` | Single Line Text | No |
| 500 | Access to remove | `access_to_remove` | Single Line Text | No |
| 600 | Business reason | `business_reason` | Multi Line Text | Yes |

## Per-stage workflow

1. I submitted the request through **Try It → Order Now → Checkout**. The requester was System Administrator, acting as hiring manager or HR, because a new joiner has no account yet.
2. A catalog item with no approval rules is approved automatically by the default flow, so I recorded a **simulated approval** in the RITM work notes, stating the exact approved scope.
3. I ran the PowerShell changes behind a **ticket gate**: the RITM number must match `^RITM\d{7}$`.
4. I posted **fulfilment notes** with the validation results and any findings.
5. I closed both catalog tasks in order (Assess or Scope Task, then Provide requested service), which closes the RITM.

| Ticket | Stage | Result |
| --- | --- | --- |
| RITM0010001 | Joiner | Closed Complete |
| RITM0010002 | Mover | Closed Complete |
| RITM0010003 | Leaver | Closed Complete |

> In a production setup the approval would be a real manager approval in the flow, and fulfilment could be automated through an integration. Both are outside the scope of Lab 1.
