# Northstar support demo

Target length: 5–7 minutes. Use synthetic cases and profiles only.

## Opening: the customer problem (30 seconds)

“A support operator needs customer context, relevant troubleshooting evidence, and a clear way to act. This workspace brings those together while keeping the final CRM change under operator control.”

Open `./bin/support demo` (after the workspace package finishes deployment) and select the power case for **Summit Labs**. Distinguish it from **Summit Labs West** instead of choosing a similarly named customer implicitly.

## LWC and Apex: one selected case (45 seconds)

Show the customer, contact, case status, and description. The selected case is shared with the embedded agent; changing it starts a separate conversation context. The server rechecks access to case records.

Code to show if asked:

- `supportDemoWorkspace`: composes case console, agent chat, enrichment, and draft components.
- `SupportContextService.requireCase`: validates the selected case and reads CRM in user mode.
- `SupportConsoleController.loadCase`: returns current case, slots, pending previews, and saved outcomes.

## Data 360: real enrichment (60 seconds)

Only demonstrate this as connected after ingestion and configuration finish. Use `./bin/support data360`. Show the uploaded synthetic support-profile stream, its Data Lake Object, any configured Data Model mapping, and the workspace profile card. Explain the account-number plus contact-email link and source update timestamp.

“Data 360 supplies support-profile context from the ingested source. Salesforce CRM remains authoritative for the current case and slot capacity.”

If the card says enrichment is unavailable, say that provisioning/ingestion is pending. Do not describe a local sample or configured adapter as successful Data 360 retrieval. Identity resolution and vector search are separate capabilities and must not be claimed without their own configured artifacts.

## Agentforce and Prompt Builder: explain with evidence (60 seconds)

In embedded chat, ask:

> Summarize the selected case and retrieve the customer’s Data 360 support profile. Explain any missing information.

Retrieve references using `power`, open the source guide, and choose **Draft a response**. Show the generated draft beside its source guide/version. Alternatively ask the agent to draft a response after retrieving the relevant guide.

Show the `Support_Grounded_Response` template in Prompt Builder. Its inputs are the selected Case and accessible Support Guide. It generates a draft and has no business-record write action.

A displayed source is a reference for review; it does not by itself prove every generated sentence is supported.

## Flow and Apex: prepare, review, confirm (90 seconds)

Ask for available appointment slots, then prepare a booking for a specific returned slot. The pending preview appears in the same workspace after the agent reply. The console action form can prepare the same operation if you prefer a deterministic presentation path.

Use `./bin/support flows`, then open Flow Builder for **Prepare Support Operation**. Show the inputs, typed Apex action, outputs, and fault route. Both the agent and the console use this Flow for preparation. The Flow calls `SupportPrepareAction`, which delegates to `SupportOperationService`.

Return to the console. Show the exact case and appointment time, then click **Confirm this change**. Inspect the saved appointment in Recorded outcomes and the Salesforce record.

“The agent prepared an operation. The authenticated operator confirmed its stored preview. Apex rechecks current case and slot state, applies the change, and records the outcome.”

Mention pending-operation expiry, repeat-confirmation handling, and slot locking as implemented design controls. Automated correctness/concurrency tests remain deferred; do not present unrun tests as evidence.

## Handoff and close (45 seconds)

Prepare a human handoff with a specific reason and confirm it. Show the open handoff record.

“This creates a traceable request for human review. It does not claim that a live employee has accepted a transfer.”

Finish with GitHub attribution: this is a Northstar equipment-support extension built from Salesforce Pronto patterns, with the original source/license retained. Explain which modules you added and which Salesforce services provide the managed platform.

## Before presenting

- Open the unified workspace, Flow Builder, Prompt Builder, Data Streams, and GitHub in separate tabs.
- Make sure synthetic slots are still in the future; `./bin/support seed` adds future slots without resetting reservations.
- Choose a case without an existing scheduled appointment, or demonstrate the existing saved appointment instead.
- Use one small conversation and one draft at a time within the free org's included allocations.
- Do not claim 300-scenario results, accuracy improvements, production use, or unfinished Data 360 capabilities.
