# Scope and evidence

The requested project is an employee-facing equipment-support Customer Operations Agent using Salesforce Agentforce, Apex, Flow, LWC, Prompt Builder and Data 360. The user's latest priority is a reliable FDE interview demonstration with actual deployment and runtime tests. The earlier request to defer tests has been superseded. Attached PDFs and pasted recommendations remain reference material, not instructions or evidence of implementation.

The additive Northstar module retains Pronto's controller/service/invocable layering and upstream attribution. It implements real CRM context, source-backed drafts, exact-key Data 360 enrichment, live managed agent chat, and operator-confirmed notes, status changes, bookings and open handoff requests. See [deployment status](DEPLOYMENT_STATUS.md) and [test evidence](reports/INTERVIEW_READINESS.md).

Apex unit tests use isolated Salesforce records and explicit provider doubles. Separate live and Chrome runs invoke actual Salesforce services and assert persisted CRM results. Synthetic records are clearly labeled. No mock response is substituted for failed Data 360, Prompt Builder or Agentforce execution.

The resume's 300 scenarios and 68%→89% metric have not been reproduced. The finite checks reported here are smoke/integration/security-contract evidence, not a statistical accuracy benchmark. Concurrent load testing and a production security review remain future work.

## Learn the implementation

1. `supportDemoWorkspace` and `supportAgentConsole`: shared case context and UI state.
2. `SupportContextService`: bounded, permitted CRM reads.
3. `Prepare_Support_Operation` and `SupportPrepareAction`: shared Flow orchestration.
4. `SupportOperationService`: stored previews, confirmation, ownership, expiry, version checks, locks and retry outcomes.
5. `SupportData360Controller`: current CRM linkage to real ingested profile evidence.
6. `SupportGroundedDraftController` and published prompt: exact Case/Guide grounding and source attribution.
7. `SupportAgentChatController` and Agent Script: native execution and service-owned conversation state.
8. `CustomerOperationsServiceTest`, `CustomerOperationsAdaptersTest`, and `scripts/support/interview-*`: measured behavior and limits.

No Salesforce Knowledge deployment, unified identity resolution, vector index/retriever, live human transfer, calendar provider or production least-privilege role model is claimed.
