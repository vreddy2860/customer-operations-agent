# Deployment status

Verified November 27, 2026, America/Los_Angeles (November 28 UTC).

Data Cloud Setup reports **live and connected**. The earlier queued workspace job `0Afg700000LeZuGCAV` completed successfully, clearing the observed OrgAdminLock. Deployment was resumed after that job succeeded.

The latest consolidated deployment is **`0Afg700000LeuiXCAR`**, **Succeeded**, 79 components, 30 tests, zero failures and zero coverage warnings. It includes the unified workspace, Apex, objects, Flow, permission metadata, Agent Script and published prompt template. The separate Data 360 connection deployment `0Afg700000Leu2bCAB` succeeded.

Customer Operations Agent **v2** was published and activated. Native runtime calls and embedded chat retrieve real CRM and Data 360 records. Prompt Builder generates actual source-backed drafts. The custom Northstar DMO and six source mappings are created, and direct DMO retrieval returns `PROFILE-001 / Premium / NS-100`. The application intentionally keeps its verified DLO query connection.

**[Open Support Workspace](https://orgfarm-a59af1a731-dev-ed.develop.lightning.force.com/lightning/n/Support_Workspace)**, or run `./bin/support demo`.

See [the deployment/testing report](reports/INTERVIEW_READINESS.md) for measured results and limits, and [the interview guide](demo/PRESENTATION.md) for rehearsal. No broad Data Cloud administrator permission was requested or assigned.
