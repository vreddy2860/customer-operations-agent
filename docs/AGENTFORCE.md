# Agentforce and Prompt Builder setup

The current learning org has the core and chat packages deployed, both custom permission sets assigned, and **Customer Operations Agent v2 active**. The prompt template is published and actual generation is verified; real managed conversations, CRM/Data 360 retrieval, and embedded LWC chat have passed live checks. For a fresh org, complete the [core app](START_HERE.md) first. You should be able to find a case and commit an operator-reviewed appointment before adding AI.

## Enable the free org features

1. In the new Developer Edition, open **Setup**.
2. Search for **Einstein Setup** and enable Einstein generative AI if it is not already enabled. Reload Setup afterward.
3. Search for **Agentforce Agents** / **Agentforce Studio** and enable Agentforce.
4. Use the included Developer Edition entitlements. Do not add paid credits or external model keys. UI labels and entitlements vary by Salesforce release.

The customization is an **employee** agent operating for authenticated support operators. It does not require a public Experience Cloud site, Messaging deployment, guest access, or a service-agent user.

## Deploy the employee agent and chat

```bash
./bin/support deploy-ai
./bin/support ai-permissions
./bin/support publish-ai
./bin/support activate-ai
./bin/support chat
```

The publish helper temporarily selects `src-support-ai` as the default source package, invokes the CLI, and restores the original project configuration. Publishing compiles the bundle and creates the executable agent; deploying source alone does not perform that step. You can also open Agentforce Builder/Studio to inspect **Customer Operations Agent** and manage versions. Grant your operator access using the agent access controls available in the org. The custom permission sets in this repository do not replace Salesforce's feature licenses, agent access, or built-in permission requirements.

The bundle uses the current Pronto Agent Script format and project API 68.0. If the org has not received that release or does not support this authoring format, keep the core deployed and create an employee agent in Builder with the actions below. This is a compatibility fallback for other orgs; the bundled agent has been published successfully in the current learning org.

| Agent action | Apex target | Meaning |
| --- | --- | --- |
| Lookup | `SupportLookupAction` | Return permitted case candidates; clarify ambiguous results |
| Knowledge | `SupportKnowledgeAction` | Return CRM guide text, IDs, names and versions |
| Availability | `SupportAvailabilityAction` | Return current future slots after validating case access |
| Prepare | Flow `Prepare_Support_Operation` → `SupportPrepareAction` | Create a pending BOOK/NOTE/STATUS/HANDOFF preview; no business commit |
| Customer profile | `SupportData360Action` | Retrieve a real linked Data 360 profile, or return an explicit unavailable state |
| Draft | `SupportDraftAction` | Generate a response draft using the selected case and reference through Prompt Builder |

Never add the `confirm` controller method as an agent action. Human confirmation happens through Support Console.

If creating the agent in Builder, use five topics: customer context, troubleshooting references, scheduling, case updates, and human handoff. Attach only the relevant subset of these six actions. Copy the behavior instructions from the committed `.agent` source: explicit identity, relevant evidence, clarification, exact slots, and no completed-write claims from preparation.

## Open chat

Use `./bin/support chat` to open the deployed chat directly. Alternatively, find **Support Agent Chat** in the Lightning navigation **All Items** list, or add that tab to the Customer Operations app with **Setup → App Manager → Customer Operations → Edit → Navigation Items**.

Select a case in the record picker before sending a message. Example conversation:

> Find the selected case and summarize the account and status.
>
> Look up the power troubleshooting guide for NS-100. Cite the guide number and version.
>
> What support appointment slots are available for this case?
>
> Prepare a booking for the slot I selected. Do not confirm it.

Open Support Console, select the same case and refresh. Inspect the pending operation, review its exact target/time, then confirm there. If a session becomes invalid, use **New conversation**. A handoff request remains pending human review; the agent must not claim a human has joined.

## Autolaunched Flow

`Prepare_Support_Operation` accepts `caseId`, `kind`, `slotId`, and `value`. It calls the same Apex preparation action and returns `isSuccess`, `message`, and `recordsJson`. A fault connector returns the Flow error. The presentation upgrade routes both agent and console preparation through this Flow; the underlying Apex service continues to own transaction rules.

## Prompt Builder

The separate Flex template accepts an accessible **Case** and **Support Guide**. This follows Pronto's versioned prompt metadata structure.

```bash
./bin/support deploy-prompts
```

In **Setup → Prompt Builder**, open **Support Grounded Response**. For invocation, the current operator uses the narrow `EinsteinGPTPromptTemplateUser` permission set. Template management is a separate administrative task. Select a model available in the free org if the sample model is unavailable. Preview using the seeded power case and power guide, then publish/activate the version when ready.

If model availability prevents metadata deployment, create a Flex template in Prompt Builder with Case input `supportCase` and Support_Guide__c input `guide`, and copy the prompt content from `src-support-prompts/main/default/genAiPromptTemplates/Support_Grounded_Response.genAiPromptTemplate-meta.xml`.

The template tells the model to use relevant supplied evidence, name the guide/version, surface missing context, and avoid claims of completed writes. It is a CRM-grounded draft template. Citation text in an answer is not a verified evidence-support score.

To use it as an agent action, create a prompt-template action referencing the published template, then add it to the agent's troubleshooting topic in Builder. Map the exact case and relevant guide from previous lookups. The deployed application exposes the template through `SupportDraftAction`; its committed Agent Script includes that action. A direct prompt-template action is an optional alternative. Retrieve your edited agent metadata into source control afterward so the repository reflects the org.

## Troubleshooting

- **Invalid action type / inactive agent:** confirm the feature is enabled, employee agent is active, user has access, and API name is exactly `Customer_Operations_Agent`.
- **Unavailable actions:** deploy the core first, assign its permission set, and refresh Builder.
- **No text returned:** the adapter supports plain `response` and `agentResponse.value.message`. Capture the org's actual output shape before extending it.
- **Pending operation does not appear:** select the matching case, use the same operator account in both tabs, and refresh Support Console.
- **Quota errors:** wait for free-org limits to reset. Do not purchase credits for the learning workflow.

Official references: [Salesforce invocation guide](https://developer.salesforce.com/blogs/2025/04/invoke-agentforce-agents-with-apex-and-flow), [current action example](https://help.salesforce.com/s/articleView?id=ai.agent_custom_invocable_action_apex_example.htm&language=en_US&type=5), [free Developer Edition](https://developer.salesforce.com/signup).
