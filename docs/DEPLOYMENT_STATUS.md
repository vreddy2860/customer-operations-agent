# Developer Edition deployment status

Updated November 27, 2026 (America/Los_Angeles).

## Completed

- Salesforce CLI authorization saved under the local alias `customer-ops`.
- Core support app deployed successfully with Metadata API 68.0: custom objects/fields, Apex, Flow, LWC, Lightning app/tabs, and permission set.
- `Customer_Operations_Support` assigned to the learning-org operator.
- Synthetic seed compiled and executed successfully: three account/contact/case fixtures, three CRM support guides, and eight future appointment slots.
- Einstein and Agentforce settings confirmed enabled; existing org settings were read, not overwritten.
- AI/chat package deployed; `Customer_Operations_AI` assigned to the operator.
- `Customer_Operations_Agent` published successfully and version 1 activated.
- `Support_Grounded_Response` deployed as a draft Prompt Builder template.

## Open the deployed app

From the project folder:

```bash
./bin/support open
./bin/support chat
```

The first opens Support Console. The second opens Support Agent Chat. In chat, select the exact synthetic case with the record picker before sending a message. Review pending changes in Support Console.

## Remaining

- No automated tests or live agent conversation/evaluation runs were performed, as requested for this implementation stage. Deployment success does not establish runtime correctness.
- Prompt preview/publication and the prompt-template action wiring remain to be done.
- Data 360 ingestion, identity resolution, scoped retrieval, and application integration remain planned work.
- No production readiness or measured task-success percentage is claimed.

## Reproducibility corrections included in source

- Added the required Lightning app form factor.
- Grouped permission metadata elements in Salesforce's accepted layout.
- Scoped Pronto's agent-username substitution to the original `src-base` package.
- Matched agent case/slot inputs to Salesforce's `lightning__recordIdType` schema.
- Added a publication helper that selects the agent source package while publishing and restores the default core package afterward.
- Used the required prompt-version identifier format.

Authorization files, detailed CLI logs, org setting snapshots, and credentials remain outside tracked source. No resume PDFs or account credentials are published.

## Presentation upgrade in progress

- Enhanced core console deployed with a shared-workspace extension point, source guide links, and Flow-based preparation.
- Prompt template published successfully; new source includes an Apex/LWC drafting path and an agent drafting action.
- Data Cloud setup started by the user. The default data-space API now responds, but the setup UI still shows model/package/metadata initialization in progress. API availability alone does not establish complete provisioning.
- The upgraded AI/workspace package is queued in Salesforce. It includes the unified workspace, draft controller, and Data 360 adapter.
- The synthetic profile CSV has not yet been ingested or configured in the app.
- Existing user access reached the Data 360 API after provisioning began; no additional Data Cloud administrator assignment was made.

Tests and live generation/evaluation remain deferred. These states will be updated after Salesforce completes deployment and real ingestion.
