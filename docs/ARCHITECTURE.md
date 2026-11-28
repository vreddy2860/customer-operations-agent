# Architecture

The equipment-support customization retains Pronto's Salesforce-native layering: LWC UI, Apex controller, service classes, invocable adapters, Flow, and an employee Agent Script. It uses separate objects for equipment operations so the original food-delivery architecture stays understandable.

```mermaid
flowchart TD
    Operator[Authenticated support operator] --> Console[Support console LWC]
    Operator --> Chat[Optional agent chat LWC]
    Console --> Controller[SupportConsoleController]
    Chat --> Bridge[SupportAgentChatController]
    Bridge --> Agent[Customer Operations employee agent]
    Agent --> Read[Lookup / availability / knowledge actions]
    Prepare[Prepare action]
    Controller --> Flow[Prepare Support Operation Flow]
    Agent --> Flow
    Flow --> Prepare
    Read --> Context[SupportContextService]
    Prepare --> Operations[SupportOperationService]
    Controller --> Context
    Controller --> Operations
    Context --> CRM[(Accounts / Contacts / Cases / guides / slots)]
    Operations --> Pending[(Pending operation)]
    Console --> Review[Operator reviews exact preview]
    Review --> Confirm[UI confirmation endpoint]
    Confirm --> Operations
    Operations --> Outcome[(Appointment / Case update / Handoff)]
```

## Source packages

`src-support` contains the core app. It does not reference any Pronto business object. Deploy it independently before optional AI features. Retained Pronto packages are not part of the narrow core deployment.

`src-support-ai` contains the employee-agent definition, optional chat UI, bridge controller, and private conversation control object. The agent uses the same services as the core console through narrow invocable and Flow actions. `src-support-prompts` contains a separate published Prompt Builder template, so model availability does not prevent deploying the core or agent.

## Data model

```mermaid
erDiagram
    Account ||--o{ Case : customer
    Contact ||--o{ Case : contact
    Case ||--o{ Pending_Operation__c : previews
    Case ||--o{ Support_Appointment__c : appointments
    Support_Slot__c ||--o{ Support_Appointment__c : booked_slot
    Case ||--o{ Handoff_Request__c : handoffs
    Case ||--o{ Support_Conversation__c : conversations
```

`Support_Guide__c` is a CRM fallback reference library with a product, issue tag, content, stable external key, and version. It is deliberately labeled as CRM content. It does not represent Salesforce Knowledge or a Data 360 search index.

## Read path

The controller searches up to 25 accessible cases by subject, number, or account name. Selecting a case re-reads case/account/contact context and loads current future slots, appointments, open handoffs, and the operator's pending previews.

Business queries explicitly use `WITH USER_MODE` and classes declare `with sharing`. Case selection is an input requiring server-side access validation. A name can match multiple accounts/cases; the UI lets the operator select the exact case. Knowledge lookup is a bounded substring match against product and issue tags, rather than a semantic retriever.

## Prepare and confirm path

1. The operator or agent supplies one of `BOOK`, `NOTE`, `STATUS`, or `HANDOFF` with typed inputs.
2. The service checks operator custom permission, accessible case, required values, and a narrow allowlist. It creates a private pending operation containing the case, selected slot or text, exact preview, current case version, and a 15-minute expiry.
3. The LWC displays the saved preview. Confirmation accepts the operation ID; it does not accept revised fields or an agent-generated `confirmed` flag.
4. The service locks the pending operation and checks owner, state, expiry, and case access. A completed operation returns its saved result on retry.
5. It locks the case and compares its modification timestamp. Scheduling additionally locks the slot, checks current capacity/start time, and checks for an existing scheduled appointment on that case.
6. It commits user-mode business DML and the system-owned control outcome in one Salesforce transaction. No external callout occurs while these locks are held.

A unique appointment operation key and operation lock protect confirmation retries. The case lock serializes scheduling attempts on the same case; the slot lock serializes capacity consumption by different cases. Serial retry, duplicate booking, full capacity, expiry, stale-case, and actor checks pass Apex tests; actual booking/replay also passes live checks. Concurrent load/race testing remains future work.

Pending-operation fields are read only in the supplied operator permission set. Narrow control-record writes run explicitly in system mode. Business-record reads/writes enforce user mode. Administrators retain the platform's normal ability to edit data and permissions; this is an admin/demo learning environment, not an isolation boundary against org administrators.

The agent action list deliberately excludes confirmation and cancellation endpoints. Instructions alone are not the enforcement mechanism: the configured agent has preparation/read actions, and the commit API checks the authenticated operator and stored operation.

## Agent conversation path

The chat UI first creates a server-side conversation for an accessible case. The bridge only accepts conversation IDs belonging to the current operator and selected case. Salesforce session IDs are kept in private service-owned state, not accepted from the browser. Managed agent invocation occurs before any DML in the message transaction.

The selected case is included as agent context. Business actions independently validate the case ID they receive; they are allowed to access any case permitted to the operator. Strictly restricting every tool call to one conversation's selected case would need an additional server-issued action context contract. The final preview is still explicit about its target case.

The bridge uses Salesforce's documented `generateAiAgentResponse` action version `1.1.0`. The optional UI renders returned text as text. It does not execute generated HTML. The agent has been published and activated in the current Developer Edition. Actual multi-turn conversations, CRM/Data 360 context, and embedded LWC responses have passed live checks. The first version disables duplicate UI submission; concurrent message turns from separate browser tabs are not serialized server-side.

## Scope limits

- No appointment cancellation/rescheduling flow, calendar provider, or Field Service dependency.
- One active scheduled appointment per case in the service path; direct administrative DML can bypass service invariants.
- Status allowlist is `New`, `Working`, `Closed`; transition policies beyond these values are future work.
- Notes append to the case description; there is no separate case-feed or journal model.
- Handoffs create records for review. They do not deliver messages, notify staff, or implement live Omni-Channel transfers.
- Interactive invocable adapters reject multi-request batches explicitly. They are not ready for record-triggered bulk workloads.
- The demo permission set grants object edits used by user-mode DML. A production design should further restrict direct slot/appointment/handoff changes and apply reviewed service authority.
- The published prompt template has a new Apex/LWC entry point and a dedicated agent action in the presentation upgrade.
- The presentation upgrade adds a Data 360 query adapter for LWC/agent use; the configured Northstar source is ingested and real retrieval has passed in LWC and Agentforce.
- Deployment/activation receipts exist for the current Developer Edition. Apex, live application, and Chrome checks are recorded in [the readiness report](reports/INTERVIEW_READINESS.md). A production security review and broad agent evaluation remain future work.

## Presentation workspace upgrade

`supportDemoWorkspace` composes the existing core console with `supportAgentChat`, `supportGroundedDraft`, and `supportCustomerProfile`. The selected case is shared by LWC properties and events. Switching cases resets the conversation; agent replies refresh pending operations and saved outcomes. AI operations disable conflicting case/action controls while in progress. The original standalone core and chat tabs remain available.

The enhanced `SupportConsoleController.prepare` runs `Prepare_Support_Operation` as a Flow interview. The agent's preparation action targets that same Flow. Flow invokes `SupportPrepareAction`, which delegates to the existing service. Confirmation stays on the operator-only endpoint.

`SupportGroundedDraftController` validates the case and guide in user mode, invokes the published `Support_Grounded_Response` Prompt Builder template, and returns draft text plus the source guide's actual ID/name/version. `SupportDraftAction` exposes that path to the agent. It does not write business records.

`SupportData360Controller` uses admin-configured schema names and current authorized case relationships to query Data 360 through `ConnectApi.CdpQuery.queryAnsiSqlV2`. The query is bounded to the exact account number and normalized contact email, with two rows maximum so ambiguity can be detected. `SupportData360Action` exposes the same result to the agent. The connection is deployed separately and enabled for the verified Northstar DLO. No local sample replaces a failed or unconfigured Data 360 result. A custom DMO and mapping also exist; direct DMO retrieval has returned the real profile. Identity resolution and vector search are outside this implementation.

## Verified integration and test boundaries

The published Prompt Builder request sets Salesforce's registered `PromptBuilderPreview` application name, following [Salesforce's Apex workshop](https://developer.salesforce.com/workshops/agentforce-workshop/prompt-builder/5-invoke-with-apex-and-lwc). It uses actual selected Case and Guide records. The template model is `sfdc_ai__DefaultOpenAIGPT4OmniMini`; agent reasoning uses the org-managed model configuration.

Production provider gateways always call native Salesforce APIs. Private `@TestVisible` gateway fields permit explicit unit-test doubles; they are not remotely callable configuration switches, and live/browser runners do not substitute responses. Domain operation failures use a catchable Apex exception so Flow and Agentforce can return failures outside an Aura request. The LWC confirmation boundary translates domain errors for display.

Data 360 access uses the operator's existing data-space access plus application-side exact CRM linkage. This demo does not prove Data 360 row-level entitlement isolation for arbitrary other callers. Tool actions validate accessible cases, but do not cryptographically bind every requested case ID to the chat selection. These are explicit production-hardening topics.
