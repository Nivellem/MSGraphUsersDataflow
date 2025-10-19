# Microsoft Graph Users – Power Platform / Power BI Dataflow

This repository provides an end-to-end example of connecting **Microsoft Graph API** (`/v1.0/users`) with **Power Platform Dataflows (Gen2)** and **Power BI Dataflows** to extract user directory information for analytics and governance reporting.

## Overview

The Dataflow retrieves all Microsoft Entra ID (Azure AD) user records using pagination, and flattens key attributes into a structured table suitable for Power BI or Dataverse storage.

The solution includes:
- Full pagination support (`@odata.nextLink`)
- `$expand=manager` relationship handling (with null-safe normalization)
- Field-level selection for performance optimization
- Power BI-ready tabular output

```graph-explorer
https://developer.microsoft.com/en-us/graph/graph-explorer
```


```Graph call
GET https://graph.microsoft.com/v1.0/users
```

### Selected Fields

`displayName, mail, jobTitle, department, country, city, officeLocation, preferredLanguage, createdDateTime, givenName, surname, userPrincipalName, id, mobilePhone, businessPhones, accountEnabled, isResourceAccount, isManagementRestricted, MailboxLitigationHoldEnabled, userType`

### Expanded Relationships

`manager($select=id,displayName,mail,userPrincipalName)`

