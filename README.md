# University Robot Database (Microsoft SQL Server)

Database behind the reception robot: buildings, departments, offices, services,
locations, indoor-navigation graph and verified Q&A.

## Run order (SSMS, SQL Server 2016 SP1+)
1. \`01_schema.sql\`            – database, tables, constraints, auto-unverify triggers
2. \`02_views_procedures.sql\`  – verified-only views, search/route procedures, \`robot_reader\` role
3. \`03_seed_data.sql\`         – SAMPLE data (replace with the real campus data)
4. \`04_test_queries.sql\`      – quick tests

## ER overview
\`\`\`mermaid
erDiagram
  Buildings ||--o{ Locations : contains
  Locations ||--o{ LocationKeywords : "search aliases"
  Locations ||--o{ NavigationEdges : "graph (from/to)"
  Locations ||--o{ Offices : hosts
  Locations ||--o{ Departments : "main office"
  Locations ||--o{ Services : "provided at"
  Departments ||--o{ Offices : has
  Departments ||--o{ Services : offers
  Locations ||--o{ KnowledgeBase : "related to"
\`\`\`

## How it prevents unverified answers
- Every content table has \`is_verified / verified_by / verified_at\`.
- The robot only reads \`vw_*\` views and \`usp_*\` procedures (role \`robot_reader\`),
  which return **verified records only**.
- Any edit to a record automatically sets \`is_verified = 0\` (triggers) until
  someone re-approves it with \`usp_VerifyRecord\`.
- \`KnowledgeBase.source\` is mandatory. Empty search result = the robot says
  "I don't have verified information" instead of guessing.

## Mapping to the robot API
| API endpoint            | Database call                          |
|-------------------------|----------------------------------------|
| \`GET /search?q=\`        | \`usp_SearchPlaces\`, \`usp_SearchServices\`, \`usp_SearchKnowledge\` |
| \`GET /places/{node_id}\` | \`usp_GetPlace\`                         |
| Navigation              | \`usp_GetRoute @from_id, @to_id, @accessible_only\` |

## Maintaining data
- Add a path between two nodes: \`EXEC usp_AddEdge 'CODE_A','CODE_B', distance_m, ...\` (stored once, used both ways).
- Approve a record: \`EXEC usp_VerifyRecord 'Locations', <id>, 'Reviewer name'\`.
- Sample phones/e-mails/names are intentionally empty – fill from official sources only.
