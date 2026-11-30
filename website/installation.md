---
description: Install Trigger Lib in a Salesforce org - deploy via button, or copy the Apex classes, custom metadata types and page layouts together with the SOQL Lib and DML Lib dependencies.
---

# Installation

<!--
 sf package version create --package "Trigger Lib" --target-dev-hub beyondthecloud-prod --installation-key-bypass --wait 30 --code-coverage

 sf package version promote --package "Trigger Lib@1.1.0-1"  --target-dev-hub beyondthecloud-prod
-->

## Install via Unlocked Package {#install-via-unlocked-package}

Trigger Lib is built on [SOQL Lib](https://soql.beyondthecloud.dev) and [DML Lib](https://dml.beyondthecloud.dev). Salesforce does not install dependencies for you, so install the packages in this order. All of them are unlocked packages with the `btcdev` namespace.

<!-- install-steps:start -->

| Step | Package           | Sandbox                                                                                     | Production                                                                                   |
| ---- | ----------------- | ------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------- |
| 1    | SOQL Lib 6.12.0   | [Install](https://test.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003dX2PIAU) | [Install](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003dX2PIAU) |
| 2    | DML Lib 4.0.0     | [Install](https://test.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003jdptIAA) | [Install](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003jdptIAA) |
| 3    | Trigger Lib 1.1.0 | [Install](https://test.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003oZaLIAU) | [Install](https://login.salesforce.com/packaging/installPackage.apexp?p0=04tP6000003oZaLIAU) |

Or with the Salesforce CLI:

```bash
sf package install --package 04tP6000003dX2PIAU --target-org your-org-alias --wait 10
sf package install --package 04tP6000003jdptIAA --target-org your-org-alias --wait 10
sf package install --package 04tP6000003oZaLIAU --target-org your-org-alias --wait 10
```

<!-- install-steps:end -->

Skip step 1 or 2 if the org already has that package in the same or a newer version.

## Deploy via Button {#deploy-via-button}

Click the button below to deploy Trigger Lib to your environment.

<a href="https://githubsfdeploy.herokuapp.com?owner=beyond-the-cloud-dev&repo=trigger-lib&ref=main">
  <img alt="Deploy to Salesforce"
       src="https://raw.githubusercontent.com/afawcett/githubsfdeploy/master/deploy.png">
</a>

::: warning
The button deploys only the repo's `package` folder: Trigger Lib with `global` modifiers, without [SOQL Lib](https://soql.beyondthecloud.dev) and [DML Lib](https://dml.beyondthecloud.dev). The deploy fails unless the org already has a `SOQL` class and a `global` `DML` class. Otherwise, use [Copy and Deploy](#copy-and-deploy).
:::

## Copy and Deploy {#copy-and-deploy}

### Trigger Lib {#trigger-lib}

**Apex**

- [`TriggerOrchestrator.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/TriggerOrchestrator.cls)
- [`TriggerOrchestratorTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/TriggerOrchestratorTest.cls)
- [`TriggerTypes.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/TriggerTypes.cls)
- [`TriggerTypesTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/TriggerTypesTest.cls)
- [`BeforeInsert.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeInsert.cls)
- [`BeforeInsertTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeInsertTest.cls)
- [`AfterInsert.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterInsert.cls)
- [`AfterInsertTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterInsertTest.cls)
- [`BeforeUpdate.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeUpdate.cls)
- [`BeforeUpdateTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeUpdateTest.cls)
- [`AfterUpdate.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterUpdate.cls)
- [`AfterUpdateTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterUpdateTest.cls)
- [`BeforeDelete.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeDelete.cls)
- [`BeforeDeleteTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/BeforeDeleteTest.cls)
- [`AfterDelete.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterDelete.cls)
- [`AfterDeleteTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterDeleteTest.cls)
- [`AfterUndelete.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterUndelete.cls)
- [`AfterUndeleteTest.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/classes/AfterUndeleteTest.cls)

**Custom Metadata Types**

- [`TriggerObject__mdt`](https://github.com/beyond-the-cloud-dev/trigger-lib/tree/main/force-app/main/default/objects/TriggerObject__mdt)
- [`TriggerHandler__mdt`](https://github.com/beyond-the-cloud-dev/trigger-lib/tree/main/force-app/main/default/objects/TriggerHandler__mdt)

**Page Layouts**

- [`TriggerObject__mdt-Trigger Object Layout`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/layouts/TriggerObject__mdt-Trigger%20Object%20Layout.layout-meta.xml)
- [`TriggerHandler__mdt-Trigger Handler Layout`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/layouts/TriggerHandler__mdt-Trigger%20Handler%20Layout.layout-meta.xml)

### SOQL Lib _(required)_ {#soql-lib}

**Apex**

- [`SOQL.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/dependencies/soql-lib/SOQL.cls)
- [`SOQL_Test.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/dependencies/soql-lib/SOQL_Test.cls)

### DML Lib _(required)_ {#dml-lib}

**Apex**

- [`DML.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/dependencies/dml-lib/DML.cls)
- [`DML_Test.cls`](https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/force-app/main/default/dependencies/dml-lib/DML_Test.cls)

::: tip
The button skips the examples. To add them to a scratch org or sandbox, run `sf project deploy start -d examples -o your-org-alias` in a clone of the repo.
:::
