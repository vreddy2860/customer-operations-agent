# Data 360 implementation

The current Developer Edition instance is **live and connected**. Three synthetic external profiles are ingested. The application retrieves an actual profile through Data 360, and the same context is available to the LWC and live Agentforce. A custom profile DMO and source mapping are also created and queryable.

```mermaid
flowchart LR
    CSV[External synthetic profile CSV] --> Stream[Northstar Support Profiles stream]
    Stream --> DLO[Northstar_Support_Profiles__dll]
    DLO --> Mapping[Six source field mappings]
    Mapping --> DMO[Northstar_Support_Profile__dlm]
    Case[Authorized current CRM Case] --> Link[Account number + contact email]
    Link --> Adapter[SupportData360Controller]
    DLO --> Adapter
    Adapter --> Card[LWC profile card]
    Adapter --> Agent[SupportData360Action / Agentforce]
```

The application intentionally uses the verified DLO connection. Direct DMO retrieval was independently verified; it is an additional model artifact, not a required detour in the application read path.

## Actual schema

| CSV source | Ingested DLO field | Mapped DMO field |
| --- | --- | --- |
| profile_id | profile_id__c | ProfileId__c (primary key) |
| crm_account_number | crm_account_number__c | CRMAccountNumber__c |
| contact_email | contact_email__c | ContactEmail__c |
| support_tier | support_tier__c | SupportTier__c |
| product | product__c | Product__c |
| updated_at | updated_at__c | SourceUpdatedAt__c |

The data space is `default`. Stream: `Northstar_Support_Profiles`; source object: `Northstar_Support_Profiles__dll`; target model: `Northstar_Support_Profile__dlm`. Salesforce also adds lineage and key-qualifier mappings. Model and mapping request payloads are in `data/support/data360/`.

## Application authorization and behavior

`SupportData360Controller` first validates access to the selected Case using CRM user-mode queries. It reads the current related Account.AccountNumber and Contact.Email, validates configured SQL identifiers, escapes literals, and issues an exact account/email query limited to two rows. A single match yields source profile ID, support tier, product and source timestamp. Zero/multiple matches or provider errors produce explicit states; no local sample is substituted.

`Support_Data360_Config__mdt.Default` contains the verified connection, deployed separately with `./bin/support connect-data360`. `SupportData360Action` exposes the same adapter to the agent. CRM remains authoritative for case status, permissions, appointment capacity and writes. Profile enrichment cannot grant write authority.

Actual DLO and DMO queries returned `PROFILE-001`, `Premium`, `NS-100` for `NS-DEMO-001 / ns-demo-001@example.test`. Chrome showed these values in the selected case's card; native Agentforce returned them in its response. See [test evidence](reports/INTERVIEW_READINESS.md).

## Explicit limits

This implements ingestion, DLO-to-custom-DMO mapping and exact-key enrichment. It does not configure identity match/reconciliation rules, a unified-person model, calculated insights, segmentation, or a semantic/vector search index/retriever. Troubleshooting grounding uses CRM `Support_Guide__c` records. The prompt template itself is grounded in Case + Guide records; Data 360 context enters the agent through its separate action.

Existing operator data-space access was sufficient. No broad Data Cloud administrator permission was added. The application linkage check is distinct from Data 360's own data-space entitlements; a production design needs separate entitlement review.

For a new org, follow [the setup procedure](DEMO_DATA360_SETUP.md). Provisioning and source ingestion are not performed by the CRM seed script.
