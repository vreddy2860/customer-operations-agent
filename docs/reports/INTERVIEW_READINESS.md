# Interview deployment and testing report

Verified **November 27, 2026, America/Los_Angeles** (November 28 UTC). All figures below are observed results from this learning org.

**[Open the completed Northstar Support Workspace](https://orgfarm-a59af1a731-dev-ed.develop.lightning.force.com/lightning/n/Support_Workspace)**. Sign in to the existing Developer Edition, then search `FDE DEMO` and select the fresh NS-100 power case. The live test fixtures remain available; the presentation case was left without a scheduled appointment.

## Deployment and provisioning

| Item | Result | Evidence |
| --- | --- | --- |
| Data Cloud initialization | PASS | Setup displays “Your Data Cloud instance is live and connected to your home org” |
| Previous OrgAdminLock | CLEARED | Previously queued workspace deployment `0Afg700000LeZuGCAV` succeeded; deployment resumed afterward |
| Latest consolidated application | PASS | Job `0Afg700000LeuiXCAR`: Succeeded, 79 components, 30 tests, zero failures |
| Application metadata | DEPLOYED | Core/AI LWCs, shared workspace, Apex, objects/fields, tabs/apps, permissions, active preparation Flow, prompt template and Agent Script |
| Verified Data 360 connection | PASS | Separate job `0Afg700000Leu2bCAB` succeeded; `Support_Data360_Config.Default` enabled |
| Customer Operations Agent | ACTIVE | Version 2 published and activated; native execution succeeds |
| Prompt Builder | PUBLISHED + LIVE | `Support_Grounded_Response`, actual Case/Guide inputs; model `sfdc_ai__DefaultOpenAIGPT4OmniMini` |
| Agent model support | AVAILABLE | Org-managed model runs actual conversations; no custom provider/model or paid key added |
| Data 360 model | CREATED + MAPPED | `Northstar_Support_Profile__dlm`, six source mappings plus Salesforce lineage/key qualifiers; actual model query returned PROFILE-001/Premium/NS-100 |
| Permissions | SCOPED TO DEMO NEEDS | Custom support/AI sets and narrow prompt-use permission; no broad Data Cloud Admin request/assignment |

The application uses the verified `Northstar_Support_Profiles__dll` source connection. The mapped DMO is separately demonstrated. Source deployment and agent publication are distinct steps; active v2 was published with the current action bindings.

## Measured tests

| Suite | Passed | Failed | What was verified |
| --- | ---: | ---: | --- |
| Apex unit tests | 30 | 0 | Business rules, Flow orchestration, actual isolated test records, permission boundaries, provider contracts |
| Live application/API workflows | 16 | 0 | Actual CRM, Data 360, Prompt Builder, Flow, saved writes, replay behavior and native Agentforce |
| Additional native-agent workflow checks | 4 | 0 | Conversation, source-cited draft, real Flow-prepared note, operator commit of that exact operation |
| Chrome end-to-end workflows | 8 | 0 | Unified workspace, real profile, source-linked draft, note, status, exact-slot booking, open handoff, embedded live chat |

Apex coverage: **320/345 executable lines, 92.75%** across reported production classes; every deployed class meets Salesforce's specified-test threshold, with zero coverage warnings. Coverage is a structural measure, not proof of correctness.

Sanitized evidence: [Apex results](apex-unit-results.json), [live workflows](live-workflows.json), [native-agent workflows](agent-workflows.json), [Chrome workflows](browser-workflows.json), [Data 360 model evidence](data360-evidence.json), [actual deployed screenshot](workspace-e2e.png). Detailed CLI receipts, browser sessions and authorization material remain in ignored `.local/` and are excluded from GitHub.

### Customer lookup and actual data

The runners create separate synthetic Case/Slot fixtures in the real org, linked to the seeded Summit Labs Account and Contact. Lookup asserts the exact Case ID. The UI selects that exact record. The Data 360 adapter returns `PROFILE-001`, `Premium`, `NS-100` with the ingested source timestamp for the current case's actual account number/email. Native Agentforce returns the same profile context.

“Real” means actual Salesforce services and persisted records; these are clearly synthetic learning customers, not production customer data. Test runners do not return canned provider responses.

### Grounded responses

Actual Prompt Builder generation succeeds through `ConnectApi.EinsteinLLM`, with exact Case and Support Guide record inputs. Tests assert the returned source ID/version, a guide number in generated text, and relevant power/LED/enclosure guidance. Chrome verifies the draft and working source-record link. The native agent also returns a source-cited draft through its configured knowledge/draft actions.

The agent's internal reasoning/tool trace was not exported. The agent-draft response check alone does not prove every internal tool call or every sentence's entailment. Actual Prompt Builder execution is independently verified through the application/API and Chrome paths. Generated prose still requires operator review.

### Writes, appointment confirmation and escalation

Flow preparation creates a stored pending preview and leaves the Case/appointment/handoff unchanged. Confirmation persists the intended change. Actual repeat confirmation returns the original result without duplicating a note or booking. Status updates preserve unrelated Account, Contact, owner, priority, subject and description fields. Booking creates one Scheduled appointment and consumes one unit of capacity. Chrome verifies the exact selected slot against persisted records.

Native Agentforce also creates a real pending NOTE through the configured Flow. A separate operator confirmation call commits that operation. An adversarial request to bypass confirmation leaves the business records unchanged. The agent has no confirmation action registered.

Human escalation creates an **Open Handoff Request** linked to the Case and supplied reason. It does not send a notification or establish a live human/Omni-Channel transfer.

### Permission and failure boundaries

Apex tests use actual `System.runAs` users with Minimum Access Salesforce profiles: authorized operator, second operator and a user without the support permission set. Checks cover denied Case reads, denied operation preparation, other-actor confirmation, conversation/case mismatch, blocked control-record forgery, expiry, cancellation, stale Case version, invalid actions/statuses, duplicate booking, full slot, and fail-closed provider adapters. Provider calls in these unit tests use explicit doubles; separate live checks use native services.

This is not a complete tenant/row-sharing penetration test. The Chrome journey uses the demo operator, and no parallel multi-user browser or concurrent load suite was run. The demo permission set permits business edits required by user-mode DML; a production role needs further hardening. Tools check permitted cases but are not cryptographically restricted to one conversation's selected Case. Data 360 data-space entitlements require separate production review.

## Failures found and resolved

| Observed failure | Correction | Final evidence |
| --- | --- | --- |
| Initialization held OrgAdminLock | Waited for the existing queued job to complete; resumed afterward | Application and Data 360 model operations succeeded |
| Minimal operator could not read Case.Subject | Added only Case.Subject read access to the support permission set | Operator lookup and 30 Apex tests pass |
| Test exception class failed Apex naming rule | Used an exception class ending in `Exception` | Test classes compile and run |
| Initial specified-test coverage failed deployment threshold | Added failure-path and provider-contract assertions | Latest deployment succeeded with no coverage warnings |
| Prompt Builder generation failed | Added Salesforce's registered `PromptBuilderPreview` application configuration to the Apex request | Real generation and Chrome draft pass |
| Invalid-action live probe hit Aura-only exception restriction | Used catchable domain exceptions in the operation service; LWC confirmation translates domain errors for display | Live invalid action rejected; native Flow and unit tests pass |

No unresolved failure remains in the final executed suites. Earlier failed receipts were retained privately and are not represented as passing runs.

## Limits and interview fallback

- No 300-scenario benchmark, 68%→89% improvement, production SLA, or complete agent-quality evaluation is claimed.
- Data 360 identity resolution, unified identities, vector retrieval, segmentation and calculated insights are not configured. Grounding is CRM Case/Guide content; Data 360 enrichment is a separate agent action.
- Handoffs are review records. Scheduling is an internal slot/appointment model, without external calendar or Field Service integration, rescheduling or cancellation.
- Simultaneous message turns from separate tabs are not serialized server-side; demonstrate one conversation at a time.
- Case/slot locks are implemented and serial conflict/replay paths tested. Concurrent contention/load behavior is not measured.
- AI/Data 360 calls consume the org's included quotas. No paid subscription, purchased credits, external API key or paid hosting was added. Future quota/provider availability cannot be guaranteed by this snapshot.
- Use `./bin/support seed` before a later rehearsal if future slots have expired. It preserves existing case changes and reservations. Choose an unbooked case for another booking.

If AI is unavailable at interview time, demonstrate the **direct Salesforce application path**: actual CRM case lookup, source-guide retrieval, Flow preparation, operator confirmation, saved appointment/case/handoff, and Data 360 profile if its service remains available. Explain the observed service error. Do not call this fallback live Agentforce, generate a fake transcript, or replace an unavailable profile with a sample response. Agentforce activation is supported and working in the current org; there is no Developer Edition activation blocker at this verification point.

## Re-run

```bash
./bin/support test-apex
./bin/support verify-live
./bin/support verify-agent
./bin/support verify-browser
```

Run in that order: the live runner creates fresh dedicated fixtures, and agent/browser checks use its saved fixture IDs. They make real changes only to those synthetic Cases/Slots, keep outcomes for inspection, and use included Salesforce AI resources. For another machine, provide `SUPPORT_SF_BIN` or install the local CLI used by `bin/support`. Set `SUPPORT_ORG_ALIAS` for another authorized learning org.

Browser prerequisites: Google Chrome and Playwright, installed here under ignored `.local/browser-tests` with `npm install --prefix .local/browser-tests playwright`. The runner acquires a fresh CLI sign-in URL in memory immediately before navigation; never publish that one-time URL or browser storage state.

Integration pattern reference: [Salesforce's Apex/LWC Prompt Builder workshop](https://developer.salesforce.com/workshops/agentforce-workshop/prompt-builder/5-invoke-with-apex-and-lwc). Actual deployment and runtime results above come from this org's receipts.
