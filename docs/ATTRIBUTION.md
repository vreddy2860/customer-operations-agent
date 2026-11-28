# Attribution and modifications

## Foundation

- Upstream: https://github.com/trailheadapps/pronto
- Baseline commit: `688614e240ce6f30740539ef0b438b4b724b0fba`
- License: Apache License 2.0; original [LICENSE.md](../LICENSE.md) retained.
- Original source packages and Git history retained. Original README copied to [upstream/PRONTO_README.md](upstream/PRONTO_README.md).

## Modifications in this derivative

- Added the Northstar equipment-support domain in independent source packages.
- Followed the upstream separation between service classes, typed invocable action adapters, Apex controllers, and Lightning Web Components.
- Adapted the employee-agent Agent Script and bundle structure for customer-support tasks.
- Adapted the Flex prompt metadata structure for case/guide grounding.
- Added operator review, a pending-operation model, appointment slots, handoffs, synthetic data, CLI shortcuts, and setup documentation.
- Updated project/package display names and default source package. Pronto remains available in the retained original packages.
- Archived upstream workflows because they require maintainer runners, secrets, and Salesforce infrastructure. No replacement CI or evaluation results are claimed.

No authorship of Salesforce's original source or managed agent platform is claimed. These changes are an AI-assisted learning implementation. The core, chat package, and draft prompt have been deployed to Developer Edition, and the employee agent is active. Automated tests and live conversation/evaluation runs have not been performed.

## References consulted

- Salesforce official Apex/Flow invocation guide: https://developer.salesforce.com/blogs/2025/04/invoke-agentforce-agents-with-apex-and-flow
- Salesforce official current invocation example (version 1.1.0): https://help.salesforce.com/s/articleView?id=ai.agent_custom_invocable_action_apex_example.htm&language=en_US&type=5
- Community integration reference supplied in the project discussion: https://github.com/sf-explorer/agentforce-lwc-client (consulted for interface/output shape; its application source was not vendored).

The user's resume and project-context PDFs were read privately as requirements references. They are not included in this repository.
