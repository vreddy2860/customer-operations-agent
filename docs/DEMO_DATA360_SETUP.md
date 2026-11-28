# Data 360 presentation setup

The demo uses three synthetic external support profiles. Org enablement alone is not profile ingestion. Wait for **Set Up Your Data Cloud Instance** to finish, including its model/package/metadata steps.

## Upload the source

1. Open Data 360 → Data Streams → New → File Upload.
2. Select `data/support/external-support-profiles.csv` from this repository.
3. Choose the default data space, the Profile category, and `profile_id` as primary key.
4. Label the stream **Northstar Support Profiles** and deploy it.
5. Wait for the stream to show a successful ingestion with three source records. Keep the generated DLO API name and exact field API names.

The source has stable profile IDs, CRM account numbers, contact emails, support tiers, products, and source update times. The CRM account/contact fixtures are seeded by `scripts/support/seed.apex`.

## Connect the real schema

The optional AI package includes `Support_Data360_Config__mdt.Default`. It starts **disabled**. Set its field values to the actual ingested DLO or mapped DMO names:

| Config field | Actual source field to select |
| --- | --- |
| Profile_Object__c | Exact DLO (`__dll`) or mapped DMO (`__dlm`) API name |
| Profile_Id_Field__c | `profile_id` source column |
| Account_Field__c | `crm_account_number` source column |
| Email_Field__c | `contact_email` source column |
| Tier_Field__c | `support_tier` source column |
| Product_Field__c | `product` source column |
| Updated_Field__c | `updated_at` source column |
| Enabled__c | Set true only after ingestion and schema are confirmed |

Do not copy guessed API names from the CSV headers: Salesforce generates API names during ingestion. Store the actual mapping in the custom metadata record and retain it in source.

`SupportData360Controller` first authorizes the selected CRM case, then derives the account number and contact email from current permitted CRM records. It issues a bounded Data 360 SQL query for those exact identifiers. It returns an explicit missing, ambiguous, unavailable, or connected state. It never replaces failed retrieval with a local profile or uses enrichment to authorize a business write.

The console calls this controller for the profile card. The agent uses the same adapter through `SupportData360Action`.

## Model mapping for the presentation

After the DLO has actual records, create a custom profile DMO and map the seven source columns into clearly named fields. Keep profile ID as the primary key and retain the CRM account number, email, source timestamp, and source links. Point the app configuration at the verified DMO after mapping is complete.

This demonstrates ingestion, DLO/DMO mapping, and authorized context retrieval. It does not by itself establish configured identity resolution, semantic search, or a unified-person model. Add those as separate milestones with their own real artifacts.

## Access

The default data-space API is accessible using the existing learning-org user after setup began. No additional Data Cloud administrator permission set has been assigned by this project. Data-stream creation still requires completed provisioning and appropriate feature access.
