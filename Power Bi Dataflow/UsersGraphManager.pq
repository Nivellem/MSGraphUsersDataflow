let
  // ===== Constants (static host; dataflow-safe) =====
  BaseUrl = "https://graph.microsoft.com",
  FirstPath = "/v1.0/users",
  PageSize = 999,
  // First page
  FetchFirst = () as record =>
    let
      Source = Json.Document(
        Web.Contents(
          BaseUrl,
          [
            RelativePath = FirstPath,
            Query   = [
              #"$top"    = Text.From(PageSize),
              #"$select" = "displayName,mail,jobTitle,department,country,city,officeLocation,preferredLanguage,createdDateTime,givenName,surname,userPrincipalName,id,mobilePhone,businessPhones,accountEnabled,isResourceAccount,isManagementRestricted,MailboxLitigationHoldEnabled,userType",
              #"$filter" = "userType eq 'Member'",
              #"$expand" = "manager($select=id,displayName,mail,userPrincipalName)"
            ],
            Headers = [ Accept = "application/json" ]
          ]
        )
      ),
      Values   = try Source[value] otherwise {},
      NextLink = try Source[#"@odata.nextLink"] otherwise null,
      NextPath =
        if NextLink <> null and Text.StartsWith(Text.Lower(NextLink), Text.Lower(BaseUrl))
        then Text.Range(NextLink, Text.Length(BaseUrl)) else null
    in
      [ Values = Values, NextPath = NextPath ],
  // Next pages: follow nextLink tail literally
  FetchNext = (path as text) as record =>
    let
      Source = Json.Document(
        Web.Contents(
          BaseUrl,
          [
            RelativePath = path,
            Headers = [ Accept = "application/json" ]
          ]
        )
      ),
      Values   = try Source[value] otherwise {},
      NextLink = try Source[#"@odata.nextLink"] otherwise null,
      NextPath =
        if NextLink <> null and Text.StartsWith(Text.Lower(NextLink), Text.Lower(BaseUrl))
        then Text.Range(NextLink, Text.Length(BaseUrl)) else null
    in
      [ Values = Values, NextPath = NextPath ],
  // Pager
  Pages = List.Generate(
      () => FetchFirst(),
      each true,
      each if _[NextPath] <> null then FetchNext(_[NextPath]) else [ Values = {}, NextPath = null ],
      each _
    ),
  PagesUntilEnd = List.FirstN(Pages, each _[NextPath] <> null or List.Count(_[Values]) > 0),
  AllItemsRaw = List.Combine(List.Transform(PagesUntilEnd, each _[Values])),
  // === NORMALIZE SHAPE: ensure every record has a 'manager' field (null if missing) ===
  EnsureManagerField = List.Transform(
      AllItemsRaw,
      (r as record) =>
        if Record.HasFields(r, "manager") then r else Record.AddField(r, "manager", null)
    ),
  // Build table
  BaseTable = if List.Count(EnsureManagerField) > 0 then Table.FromRecords(EnsureManagerField) else #table({}, {}),
  // === OPTIONAL: expand the manager object safely into flat columns ===
  ExpandManager = if Table.HasColumns(BaseTable, "manager")
    then
      let
        // If some rows have manager = null, expansion yields nulls (safe).
        // Because we've guaranteed the 'manager' column exists, expansion will not throw.
        Expanded =
          Table.ExpandRecordColumn(
            BaseTable,
            "manager",
            {"id","displayName","mail","userPrincipalName"},
            {"manager.id","manager.displayName","manager.mail","manager.userPrincipalName"}
          )
      in
        Expanded
    else
      BaseTable,
  #"Transform columns" = Table.TransformColumnTypes(ExpandManager, {{"displayName", type text}, {"mail", type text}, {"jobTitle", type text}, {"department", type text}, {"country", type text}, {"city", type text}, {"officeLocation", type text}, {"preferredLanguage", type text}, {"createdDateTime", type datetime}, {"givenName", type text}, {"surname", type text}, {"userPrincipalName", type text}, {"id", type text}, {"mobilePhone", type text}, {"businessPhones", type text}, {"accountEnabled", type text}, {"isResourceAccount", type text}, {"isManagementRestricted", type text}, {"userType", type text}, {"manager.id", type text}, {"manager.displayName", type text}, {"manager.mail", type text}, {"manager.userPrincipalName", type text}}),
  #"Replace errors" = Table.ReplaceErrorValues(#"Transform columns", {{"displayName", null}, {"mail", null}, {"jobTitle", null}, {"department", null}, {"country", null}, {"city", null}, {"officeLocation", null}, {"preferredLanguage", null}, {"createdDateTime", null}, {"givenName", null}, {"surname", null}, {"userPrincipalName", null}, {"id", null}, {"mobilePhone", null}, {"businessPhones", null}, {"accountEnabled", null}, {"isResourceAccount", null}, {"isManagementRestricted", null}, {"userType", null}, {"manager.id", null}, {"manager.displayName", null}, {"manager.mail", null}, {"manager.userPrincipalName", null}})
in
  #"Replace errors"