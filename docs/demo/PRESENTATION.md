# Salesforce FDE interview rehearsal

**[Open Northstar Support Workspace](https://orgfarm-a59af1a731-dev-ed.develop.lightning.force.com/lightning/n/Support_Workspace)** or run `./bin/support demo`. This is the deployed application, with actual CRM records, ingested Data 360 profiles, live Agentforce and Prompt Builder.

Use the 45-minute interview as a conversation. Prepare a 10–12 minute live journey and deeper technical explanations for the remaining time. Adjust to the interviewer's agenda.

## Suggested 45-minute allocation

| Time | Focus |
| --- | --- |
| 0–4 min | Customer problem, operational constraints, success criteria |
| 4–10 min | Architecture and platform decisions |
| 10–22 min | Live end-to-end workflow |
| 22–32 min | Apex/Flow/LWC/Data 360 implementation deep dive |
| 32–38 min | Measured tests, permission boundaries, failure handling |
| 38–45 min | Tradeoffs, next steps and questions |

Opening: “A support operator needs the right customer context, relevant evidence and a reliable way to act. I adapted Salesforce Pronto's layering into an equipment-support workspace. The agent can retrieve and prepare; Apex enforces the separate operator confirmation step.”

Clearly state that Northstar, its customers, guides and equipment are synthetic learning data. Salesforce supplies the managed platform/LLM runtime. Explain which modules you added and the original Apache-licensed Pronto base.

## Live journey: 10–12 minutes

1. **Select the exact customer (1 minute).** Search `FDE DEMO` and choose the fresh NS-100 power case for Summit Labs. Distinguish it from Summit Labs West. Show Account, Contact, current status and description. The selected Case is shared across the LWC components.
2. **Show actual Data 360 context (1 minute).** The card should show PROFILE-001, Premium, NS-100 and a source timestamp. Explain exact account-number/email linkage. Open the Northstar Support Profiles stream and its model mapping in another tab. CRM remains authoritative for current case state and write authorization.
3. **Run live Agentforce (2 minutes).** Ask: “Summarize this selected case and retrieve its actual Data 360 profile. Include the support tier and product. Make no changes.” Explain that the chat invokes the active employee agent with the authenticated operator context.
4. **Ground a response (2 minutes).** Retrieve `power` references; show the source record and version. Click **Draft a response**. Show the generated draft and its source link. Explain the published Prompt Builder template's actual Case/Guide inputs. Review its prose; citations alone do not prove every sentence is supported.
5. **Show the agent-to-Flow path (2 minutes).** Ask: `For the selected case, prepare a NOTE with the exact text "Reviewed NS-100 power guidance with customer". Do not confirm or commit it.` Inspect the new pending preview in the same workspace. Show that Description is unchanged, then click **Confirm this change** and show the saved note.
6. **Confirm a booking (2 minutes).** Use the action form: Book support appointment → future slot → Prepare change preview. Show exact case/time and separate confirmation. Confirm and show the Scheduled appointment under Recorded outcomes. The form uses the same preparation Flow as the agent.
7. **Escalate honestly (1 minute).** Prepare and confirm a human handoff with a specific reason. Show its Open status. This is a traceable review request; no live employee transfer or notification is claimed.

A status change is a useful optional action: choose Change case status → Working → preview → confirm → show the real Case status.

## Code and platform tabs to prepare

| Artifact | What to explain |
| --- | --- |
| `supportDemoWorkspace` | Composition, shared selected Case, component events and busy state |
| `SupportContextService` | Bounded lookup, accessible Case validation, explicit user-mode queries |
| `Prepare_Support_Operation` in Flow Builder | Inputs, typed Apex action, outputs and fault path; both UI and agent use it |
| `SupportOperationService` | Stored preview, 15-minute expiry, owner and Case version, allowlist, locks and idempotent result |
| `SupportData360Controller` | Current CRM linkage, actual query, LIMIT 2, exact match/ambiguous/unavailable handling |
| Northstar Data Stream / custom DMO | Real ingestion, six mapped fields, direct model query; no identity resolution claim |
| `Support_Grounded_Response` in Prompt Builder | Published version, Case/Guide grounding, registered application configuration, model |
| Agent Script / Agentforce Builder | Six narrow actions, managed model, active v2; confirmation action deliberately absent |
| [Readiness report](../reports/INTERVIEW_READINESS.md) | 30 Apex, 16 live API, 4 agent workflow, 8 browser checks; exact limits |
| GitHub | Pronto attribution, additive support packages, reproducible source and sanitized evidence |

## Engineering explanations worth rehearsing

- **Why Flow plus Apex?** Flow makes preparation orchestration visible to admins; Apex centralizes authorization, state invariants and atomic confirmation. LWC supplies a usable operator workspace. No business write is authorized by agent prose.
- **Why a stored operation?** Confirmation references the saved operation ID, not revised fields supplied by the browser or an agent-generated approval flag. Ownership, expiry and current access are checked again. A stale Case requires a new preview.
- **Why locks and an operation key?** Locking the operation/case/slot serializes the service's critical section. Repeating confirmation returns the stored outcome; booking has a unique operation key. Serial conflicts and replay are tested; load/concurrent-race performance is not measured.
- **What does Data 360 add?** An ingested external profile and a mapped model supply source-backed tier/product context. The app currently queries the verified DLO directly; the DMO is separately queryable. This is exact-key enrichment, not unified-person identity resolution or vector search.
- **Where is grounding?** CRM support Guide + Case fields feed Prompt Builder; guide identity/version comes back with a source link. The agent's separate Data 360 action supplies profile context. Avoid describing the prompt as a configured Data 360 vector retriever.
- **How did testing change the design?** Minimum-access tests found missing Case.Subject FLS. Live testing found the required Prompt Builder application name and an Aura-only exception in the service. Each was corrected, deployed and rerun. Use the report for evidence.
- **What comes next?** Production role/entitlement design, stricter per-conversation tool scope, concurrent contention tests, real human routing, scheduling lifecycle, and a versioned agent evaluation suite.

## Rehearsal preparation and fallback

Open workspace, Agentforce Builder, Flow Builder, Prompt Builder, Data Streams and GitHub tabs before the interview. Use a fresh case without a scheduled appointment. `./bin/support seed` adds future slots without resetting existing reservations if dates have expired. The verification runners also leave an unbooked `FDE DEMO` case.

Run one conversation and one generation at a time within the included free-org allocations. Avoid a long bulk run immediately before the interview. A fresh conversation helps if an old session expires.

If a provider is unavailable, acknowledge its actual error and use the direct console controls to show real CRM → Flow → preview → operator confirmation → persisted result. Source references remain readable without generation. Describe this as the direct application fallback; do not pretend it is a live agent interaction. The current verified org does support Agentforce activation and actual execution.

Do not claim production usage, 300 evaluated scenarios, a 68%→89% result, configured identity resolution, semantic search or a live human accepting the handoff. Keep the distinction between implemented controls, executed tests and future work explicit.
