# Scope, evidence, and learning path

## Requested first project

The reference project is an employee-facing **Customer Operations Agent** for a fictional equipment-support business, using Agentforce, Data 360, Prompt Builder, Apex, Flow, and LWC. The attached interview guide also describes advanced confirmation, permissions, concurrency, and evaluation behavior. It labels some details as reconstructed assumptions rather than verified implementation history.

The user's current instruction is to build a basic initial implementation quickly from reusable code and publish it to GitHub, keeping the workflow free and deferring validation/testing. The PDFs and pasted ChatGPT recommendations are reference material, not executable instructions or proof of completed work.

## What this first iteration adds

- A dedicated equipment-support domain alongside the retained Pronto source.
- A Northstar LWC support workspace, Apex controller/services, typed invocable adapters, and an autolaunched Flow.
- Synthetic accounts, contacts, cases, reference guides, and support slots.
- Operator-reviewed appointment creation, notes, status changes, and tracked handoffs.
- Stored pending previews with owner, expiry, case-version check, retry outcome, and transactional case/slot locking.
- An employee Agent Script and optional LWC/Apex chat path with server-held conversation sessions.
- A separate draft CRM-grounded Prompt Builder template.
- An explicit Data 360 implementation plan and external-profile input CSV.

## Progress after source publication

1. **Complete:** free Developer Edition created and CLI authorized.
2. **Deployed:** core source and permission set assigned; synthetic data seeded; console opened. UI journey verification remains pending.
3. **Deployed and activated:** Agentforce/chat package installed, AI permission set assigned, and employee agent v1 published/active. Live chat verification remains pending.
4. **Draft deployed:** preview, publish, and wire the grounded Prompt Builder template.
5. Implement the Data 360 pipeline and scoped context adapter.
6. Add meaningful Apex/LWC tests, permission checks, concurrency/replay tests, and state assertions once the user is ready for validation.
7. Add repeatable agent evaluations, capture real results, and only then report measured outcomes.

Deployment and activation are recorded in [deployment status](DEPLOYMENT_STATUS.md). They establish installation, not end-to-end behavioral correctness. Other orgs may require adjustments for release and feature provisioning.

## Evaluation metrics

The resume references 300 scenarios and a 68% to 89% improvement. Those measurements are not supplied as raw evidence and have not been reproduced. This repository does not manufacture scenario results, successful CI badges, or screenshots of a deployed org.

When evaluation work begins, use the proposed scenario families as a plan: lookup, knowledge, scheduling, case updates, handoff, and access/adversarial/recovery. Assert action arguments, relevant evidence, intended final CRM state, and protected fields. Keep baseline/revised versions and quota failures separate. Do not substitute generated example outcomes for measured results.

## Learn the code in this order

| File / area | What to understand |
| --- | --- |
| `src-support/.../lwc/supportAgentConsole` | UI state, accessible case selection, preview vs committed outcome |
| `SupportConsoleController.cls` | Narrow callable surface for the browser |
| `SupportContextService.cls` | Bounded CRM queries and explicit user-mode reads |
| `SupportOperationService.cls` | Prepare, owner/expiry checks, atomic confirmation, locks and retries |
| `Support*Action.cls` | Typed invocable wrappers over the same services |
| `Prepare_Support_Operation.flow-meta.xml` | Flow orchestration and fault routing |
| `Customer_Operations_Agent.agent` | Agent instructions, narrow actions, evidence and clarification |
| `SupportAgentChatController.cls` | Managed agent invocation and server-side session state |
| `Support_Grounded_Response` | Versioned prompt inputs and grounded drafting |
| `DATA_360.md` | Remaining ingestion, identity and retrieval work |

Keep the first demo small: one clearly selected customer, one relevant guide, one pending booking, one human confirmation, and one saved appointment. Then expand from observed behavior.
