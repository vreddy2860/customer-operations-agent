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
