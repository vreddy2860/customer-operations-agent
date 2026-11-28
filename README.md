# Customer Operations Agent

**Northstar equipment support · Salesforce portfolio implementation**

![Customer Operations Agent architecture](docs/assets/overview.svg)

A Salesforce support workspace for looking up customer cases, retrieving troubleshooting references, and preparing appointments, support notes, status updates, and human handoffs. Operators review an exact preview before committing a change.

Built on [Salesforce Pronto](https://github.com/trailheadapps/pronto), with the upstream source and Git history retained under the Apache 2.0 license. The equipment-support module is an additive customization; Pronto's food-delivery objects have not been relabeled as equipment records.

**Start with [the beginner setup guide](docs/START_HERE.md).** No paid hosting, external LLM API key, or credit card is needed for the intended learning setup. Salesforce AI features depend on your Developer Edition's included entitlements and quotas.

## Implementation status

This repository contains source code for an initial implementation. **It has not yet been deployed to a Salesforce org or tested.** Automated validation and evaluation are deferred for this first iteration.

| Area | In this repository | Needs an org / follow-up |
| --- | --- | --- |
| Customer and case context | Apex queries with explicit user mode; case selection in LWC | Deploy and assign permissions |
| Support console | Northstar branding, case inbox, references, change previews, saved outcomes | Open in Salesforce Lightning |
| Scheduling and CRM updates | Slots, appointments, notes, status changes, handoffs | Seed records and exercise in Developer Edition |
| Operator confirmation | Pending operations, 15-minute expiry, owner checks, replay handling, case/slot locks | Runtime verification deferred |
| Agentforce | Employee Agent Script, four typed Apex actions, optional Apex/LWC chat bridge | Enable Agentforce, deploy, activate, grant access |
| Flow | Autolaunched preparation flow with a fault path | Available to Flow Builder after core deploy |
| Prompt Builder | Draft Flex template with case + CRM-guide inputs | Deploy separately, select available model, preview and publish |
| Data 360 | Synthetic external-profile CSV and [configuration plan](docs/DATA_360.md) | Ingestion, mappings, identity resolution, search/retriever, and integration are not implemented |
| Evaluation | Future work described in [scope and roadmap](docs/PROJECT_SCOPE.md) | No evaluation runs or measured success percentages |

## Quick start

Create a free [Salesforce Developer Edition with Agentforce and Data 360](https://developer.salesforce.com/signup), activate your email, and install [Node.js 22+](https://nodejs.org/en/download) and the [Salesforce CLI](https://developer.salesforce.com/tools/salesforcecli).

From the project folder:

```bash
./bin/support login
./bin/support deploy
./bin/support permissions
./bin/support seed
./bin/support open
```

The core is intentionally independent of Pronto's site, Messaging, Headless Experience Layer, MCP server, and food-delivery data. Use the narrow deployment command above. A blanket project deployment includes the retained upstream packages and their additional prerequisites.

To add the agent after the core works:

```bash
./bin/support deploy-ai
./bin/support ai-permissions
```

Then activate **Customer Operations Agent** in Salesforce Setup and grant your user access. See [Agentforce setup](docs/AGENTFORCE.md) for chat, prompt setup, and troubleshooting.

## Walk through the first scenario

1. Open **Customer Operations** from the Salesforce App Launcher, or use `./bin/support open`.
2. Search for `Summit`. Select the case for **Summit Labs**, distinguishing it from **Summit Labs West**.
3. Retrieve references with the issue tag `power`. Inspect the source guide number and version.
4. Choose **Book support appointment**, select a future slot, and prepare a preview.
5. Review the case number and UTC time. Confirm the exact preview, then inspect the appointment under **Recorded outcomes**.
6. Prepare a support note or handoff reason and confirm it. A handoff is an open request for human review; it does not simulate a live human accepting a transfer.

## Structure

```text
src-support/          Equipment-support objects, Apex, Flow, console, permissions
src-support-ai/       Employee Agent Script, optional chat bridge and conversation state
src-support-prompts/  Optional Prompt Builder Flex template
scripts/support/     Synthetic data seed (Apex)
data/support/        Synthetic external support profiles for later Data 360 setup
bin/support          Beginner-friendly CLI entry point
src-base/            Retained Salesforce Pronto core source
src-site/            Retained Pronto support site (not required for this module)
src-queues/          Retained Pronto queues
src-headless/        Retained Pronto Headless Experience Layer source
docs/                Setup, architecture, scope, learning path, attribution
```

## Design and limits

The implementation follows Pronto's service/controller/invocable-action structure. Agent actions can read information and prepare an operation. The confirmation endpoint is available to the authenticated operator UI and is not registered as an agent action. Business data access uses user mode; internal pending-operation and conversation state use narrowly scoped system-mode access with actor checks.

This first version targets a learning Developer Edition and an admin/demo operator. It does not provide production authorization hardening, appointment cancellation/rescheduling, live calendar integration, automatic queue routing, a complete knowledge retrieval system, or a bulk automation API. Interactive invocable adapters explicitly reject batches larger than one request. The supplied permission set includes business-object edits needed by the demo; it is not a production least-privilege role. Read [architecture and limitations](docs/ARCHITECTURE.md).

## Attribution

Based on [trailheadapps/pronto](https://github.com/trailheadapps/pronto), baseline `688614e240ce6f30740539ef0b438b4b724b0fba`. See [LICENSE.md](LICENSE.md), [attribution](docs/ATTRIBUTION.md), and the [preserved upstream README](docs/upstream/PRONTO_README.md). Original upstream CI workflows are archived under `docs/upstream/workflows/`; they require Salesforce-maintainer infrastructure and are not enabled for this customization.

This is a learning implementation with synthetic data. No deployment, production usage, or 300-scenario/68%→89% evaluation result is claimed.
