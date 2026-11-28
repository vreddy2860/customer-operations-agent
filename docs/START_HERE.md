> Current org: [the unified demo is deployed](DEPLOYMENT_STATUS.md). These are fresh-org setup instructions; you do not need to recreate your accounts or org.

# Start here: your first Salesforce project

The current workspace is connected to the free Developer Edition: core/chat deployment, synthetic seed, permission assignments, and employee-agent activation are complete. Use `./bin/support open` for the core console or `./bin/support chat` for agent chat. The unified workspace, actual Data 360 retrieval, Prompt Builder and live conversations have passed Apex/live/browser verification. Use `./bin/support demo` for the integrated presentation. See [deployment status](DEPLOYMENT_STATUS.md).

For a fresh setup, the fastest route is: GitHub source → free Developer Edition → core support app → Agentforce → optional Prompt Builder → Data 360. You can publish source before creating an org. A live Salesforce demo needs the org.

## 1. Create the free accounts

**GitHub:** use your `vreddy2860` account. Sign in in your browser when GitHub CLI requests device authorization. Never paste a GitHub token into chat or a tracked file.

**Salesforce:** visit https://developer.salesforce.com/signup. Choose the free Developer Edition offering Agentforce and Data 360, rather than a paid Sales Cloud trial. Use a reachable email, complete verification, and create your password. Salesforce usernames must be globally unique and have email format; the username can differ from your reachable email. Save the login URL and username privately. No credit card or paid subscription is needed for this workflow.

If the signup asks you to buy a plan or requires payment, stop that signup and return to the Developer Edition link. If Salesforce declines provisioning, do not buy a license to continue this project; publish the code first and resolve free-org access separately.

You do not need AWS, Heroku, a paid database, an OpenAI API account, or a separate website host.

## 2. Local tools

On the original workspace, Node.js, GitHub CLI, and Salesforce CLI were downloaded into ignored `.local/` directories. `bin/support` detects the local Salesforce CLI. Those tools and sign-in credentials are intentionally excluded from GitHub.

On a fresh computer, install:

1. Node.js **22 or later**: https://nodejs.org/en/download
2. Salesforce CLI: https://developer.salesforce.com/tools/salesforcecli (or `npm install --global @salesforce/cli` after installing Node)
3. VS Code (optional but useful): https://code.visualstudio.com
4. VS Code **Salesforce Extension Pack** and **Agentforce DX** extension when you reach the agent stage.

There is no need to run `npm install` for the initial Salesforce source deploy. The root Node dependencies are retained upstream lint/test tools, and are not required by the native Salesforce test runners.

## 3. Connect your org

From Terminal in the project folder:

```bash
./bin/support login
```

A browser opens. Sign in to the Developer Edition you just created and allow the Salesforce CLI connection. The alias is `customer-ops`. The script always uses that alias explicitly; it does not need to change your global default org.

Use a dedicated new learning org. Do not point the seed script at an employer or production org.

## 4. Deploy the first working slice

```bash
./bin/support deploy
./bin/support permissions
./bin/support seed
./bin/support open
```

Run each command only after the previous command succeeds. The core deployment runs its service test class. Use `./bin/support deploy-all` for an atomic core + AI + prompt installation with both Apex test classes. Production deployments have additional requirements.

The seed creates synthetic accounts, contacts, cases, guide records, and eight future one-hour slots. Re-running preserves case changes, appointments, and existing slot reservations. Guides are updated by stable external keys. Newly dated slots are added as needed. It is a demo seed, not a concurrent migration tool.

If the app is not in the App Launcher, search for **Customer Operations**, or open **Support Console** from the navigation menu. Refresh the browser after assigning permissions.

## 5. Learn the core through one action

Open the power case for Summit Labs. Follow the walkthrough in the README. You can learn the complete core flow without enabling AI first:

`LWC → Apex controller → service → pending preview → human click → committed CRM records`.

Salesforce stores dates in UTC. The slot picker uses your browser's timezone; the confirmation preview displays UTC explicitly. Check the preview before confirming.

## Presentation upgrade

After deploying the updated core, deploy the published prompt and upgraded AI package, grant prompt-use access, then publish and activate the updated agent:

```bash
./bin/support deploy-prompts
./bin/support deploy-ai
./bin/support prompt-permissions
./bin/support publish-ai
./bin/support activate-ai
./bin/support demo
```

Data 360 needs the actual source upload and connection step in [DEMO_DATA360_SETUP.md](DEMO_DATA360_SETUP.md). The connection is deployed separately with `./bin/support connect-data360` after source ingestion and type deployment.

## 6. Add Agentforce

Follow [AGENTFORCE.md](AGENTFORCE.md). Enable Einstein and Agentforce, deploy the optional agent package, activate the employee agent, assign permissions, and start a conversation. That stage uses included Salesforce AI resources and is subject to your org's limits. Do not add paid credits or external model keys for this project.

## 7. Connect Data 360

The current learning org already has successful ingestion, mapping and real profile retrieval. For a fresh org, follow [DEMO_DATA360_SETUP.md](DEMO_DATA360_SETUP.md). Ingestion is separate from `seed`; use actual stream/schema names. See [current evidence](reports/INTERVIEW_READINESS.md).

## Common first-run issues

| Symptom | Next action |
| --- | --- |
| `sf` / `node` missing | Install the free tools above, reopen Terminal, and rerun the command |
| Salesforce shows “Stay Tuned… We are setting things up” | Salesforce documents a network propagation delay; wait 20–30 minutes before retrying. See the [official troubleshooting guide](https://help.salesforce.com/s/articleView?id=004577002&language=en_US&type=1). |
| Browser signs into a different Salesforce org | Sign out of that browser account; rerun login with the new Developer Edition |
| `Invalid type` / missing fields | Deploy `src-support` before AI, prompts, or seed |
| Deployment references Pronto Messaging, HXL, queues, or a support site | Use `./bin/support deploy`, not a blanket `sf project deploy start` |
| Insufficient privileges | Assign the core permission set; for the first walkthrough use the new DE administrator |
| Status update rejects `Working` | Check the org's Case Status values and update the allowed statuses in service and LWC together |
| No slots | Rerun the seed to add future dates; existing reservations are preserved |
| Preview is stale / expired | Refresh the case and prepare a new preview |
| Slot filled | Refresh availability and select another slot |
| AI source rejects API 68 / Agent Script | Confirm the org's release and tooling support the current Pronto Agent Script format. Keep the core app and use Builder setup described in the agent guide |
| AI limits exhausted | Wait for the quota to reset; avoid bulk generation. Do not enable paid usage |

## Publishing from another computer

Install GitHub CLI if needed (https://cli.github.com), then:

```bash
gh auth login
# If the repository already exists, use git clone instead of creating it again.
gh repo create vreddy2860/customer-operations-agent --public --source . --remote origin
# Review staged files before committing; keep .local, .sf, .env and PDFs untracked.
git push --set-upstream origin customer-operations-agent
```

A GitHub fork can be used instead if you prefer GitHub's visible fork relationship. The project preserves upstream history and attributes Pronto whether published as a fork or a new derivative repository. Repository creation/push requires your authenticated account.
