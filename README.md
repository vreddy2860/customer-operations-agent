# Customer Operations Agent

**Northstar equipment support · Salesforce FDE interview demo**

A deployed Salesforce workspace combining real CRM cases, ingested Data 360 profiles, live Agentforce, source-linked Prompt Builder drafts, and Flow/Apex operations that require operator confirmation. All business data is synthetic, stored and retrieved through actual Salesforce services.

**[Open the deployed workspace](https://orgfarm-a59af1a731-dev-ed.develop.lightning.force.com/lightning/n/Support_Workspace)** — requires access to the learning org.

![Deployed Northstar workspace](docs/reports/workspace-e2e.png)

Built from [Salesforce Pronto](https://github.com/trailheadapps/pronto), with upstream history and Apache 2.0 licensing retained. The equipment-support module adds its own objects and behavior alongside the original food-delivery source. See [attribution](docs/ATTRIBUTION.md).

## Verified functionality

| Area | Deployed behavior | Evidence |
| --- | --- | --- |
| LWC workspace | Shared case selection, live profile, chat, references, draft, actions and saved outcomes | Eight Chrome workflow checks passed |
| CRM and Apex | User-mode record reads/writes; bounded lookup; note and status updates | Apex and live state assertions |
| Flow | Console and agent invoke `Prepare_Support_Operation` | Real pending previews and confirmed outcomes |
| Agentforce | Customer Operations Agent v2 active; actual managed execution in embedded chat | Real CRM/Data 360 responses and tool checks |
| Prompt Builder | Published `Support_Grounded_Response`, actual Case + Guide inputs, source/version link | Native generation in API and browser |
| Data 360 | Three ingested profiles; exact account/email retrieval; custom DMO mapped | Actual DLO and DMO query results |
| Confirmation | Actor/expiry/version checks, stored preview, slot locks and replay outcome | 30 Apex tests passed; live replay checks |

The [deployment and testing report](docs/reports/INTERVIEW_READINESS.md) records exact jobs, results, resolved failures, and limitations. This is a tested learning demo; no production deployment or 300-scenario accuracy result is claimed.

## Run the interview demo

```bash
./bin/support demo
```

Follow the [45-minute interview guide and live walkthrough](docs/demo/PRESENTATION.md). Start with a fresh `FDE DEMO` case, retrieve its real profile, ask the embedded agent for context, draft a source-backed response, and confirm an operation. Handoffs create open review requests; no live human transfer is implemented.

If AI is unavailable during the presentation, use the same console to retrieve actual CRM references and prepare/confirm real changes. Label this as the direct application path. It does not simulate an agent response.

## Reproduce in a learning org

Use [the setup guide](docs/START_HERE.md), [Agentforce guide](docs/AGENTFORCE.md), and [Data 360 setup](docs/DEMO_DATA360_SETUP.md). No external LLM key, paid hosting, or purchased credits were added. Included Developer Edition quotas and feature availability still apply.

```bash
./bin/support login
./bin/support deploy-all
./bin/support permissions
./bin/support ai-permissions
./bin/support prompt-permissions
./bin/support seed
./bin/support publish-ai
./bin/support activate-ai
./bin/support demo
```

Data 360 source upload, model mapping, and the verified connection are separate steps. Source deployment does not ingest the CSV. Do not blanket-deploy retained Pronto packages: they have additional site/Messaging prerequisites.

## Verification

```bash
./bin/support test-apex
./bin/support verify-live
./bin/support verify-agent
./bin/support verify-browser
```

The live checks create dedicated synthetic CRM cases and slots and invoke actual Salesforce AI/Data 360 services. Browser checks require Playwright and Chrome, as documented in [the readiness report](docs/reports/INTERVIEW_READINESS.md). Credentials, browser sessions, and detailed raw receipts stay under ignored `.local/`.

## Source map

| Directory | Purpose |
| --- | --- |
| `src-support` | Equipment objects, controllers/services, core LWC, Flow, permissions and service tests |
| `src-support-ai` | Agent Script, shared workspace, chat bridge, Data 360/draft adapters and contract tests |
| `src-support-prompts` | Published Prompt Builder Flex template |
| `config/data360` | Separate verified source connection metadata |
| `data/support` | Synthetic CSV and Data 360 model/mapping requests |
| `scripts/support` | Seed and real-org verification runners |
| `docs/reports` | Sanitized test evidence and deployed screenshot |
| `src-base`, `src-site`, `src-queues`, `src-headless` | Retained Pronto source, outside the support deployment |

Read [architecture and limits](docs/ARCHITECTURE.md) and [scope](docs/PROJECT_SCOPE.md). Identity resolution, semantic/vector search, live Omni-Channel routing, calendar integrations, appointment rescheduling, and production role hardening remain future work.
