---
title: Partner deployments
description: Deploy an agent for each of your users from your own backend, over REST or MCP.
---

A partner deployment lets your product create agents in your Keiki organization on behalf
of your own users. Your backend calls the developer API (or an MCP client calls the same
tools), names the user with an `external_ref` you choose, and Keiki creates the agent,
connects the channels you asked for, and bills them to your organization's plan. Your users
never need a Keiki account: you decide what each of them sees.

Every deployment lives in your organization. `external_ref` is unique per organization, so
one user maps to one agent, and repeating a request updates that agent rather than creating
another.

## Authenticate

Create an **org-wide** API key (one not bound to a single agent) in the dashboard and send
it as `Authorization: Bearer <key>`. Creating and deleting deployments needs the
`deployments:write` scope; reading needs `deployments:read` or `deployments:write`. A `*`
key does everything. Agent-bound keys receive `403`.

The organization is always the one the key belongs to. Nothing in the request can select
another.

## Endpoints

### Skill library

An org-wide key with `skills:write` can add a skill to the shared library:

```http
POST /api/v1/developer/skills
Content-Type: application/json

{"name":"Generate a report","description":"Reporting instructions","content":"# Markdown..."}
```

The `201` response is `{"skillId":"<skill-id>"}`. IDs are strings, not numeric indexes.
`description` defaults to empty and `kind` defaults to `skill` (or use `document`).
Content may be Markdown or plain text, up to 2 MB UTF-8.

| Endpoint | What it does |
| --- | --- |
| `GET /api/v1/developer/skills` | List `{ skills: [...] }` summaries without content. |
| `POST /api/v1/developer/skills` | Create a library skill. |
| `GET /api/v1/developer/skills/:id` | Read `{ skill: {...} }`, including content. |
| `PATCH /api/v1/developer/skills/:id` | Edit name, description, content or kind; omitted fields stay unchanged. |
| `DELETE /api/v1/developer/skills/:id` | Delete a skill and its attachments. |

Reads accept `skills:read` or `skills:write`; writes require `skills:write`.
Wildcard keys also work. Agent-bound keys receive `403`; another organization's
skill ID receives `404`.

Set `skills: ["<skill-id>", "<another-skill-id>"]` in a deployment request to
replace its attached skills. Omit `skills` to leave them unchanged; `skills: []`
detaches all. Unknown or foreign IDs receive `400` before the deployment is saved.
Deployment responses include `skills`, the attached IDs. The Code Mode `deploy_agent`
tool accepts the same field.

### Deployment endpoints

| Endpoint | What it does |
| --- | --- |
| `POST /api/v1/developer/deployments` | Create or update an agent and connect channels. |
| `GET /api/v1/developer/deployments/:external_ref` | Read one deployment. |
| `DELETE /api/v1/developer/deployments/:external_ref` | Disconnect channels and remove one deployment. |
| `DELETE /api/v1/developer/deployments/:external_ref/channels/:type` | Disconnect one channel and keep the deployment. |
| `GET /api/v1/developer/trace-exporters` | List trace exporters configured for the organization. |
| `POST /api/v1/developer/trace-exporters/:id/agents` | Attach one agent to an existing trace exporter. |
| `DELETE /api/v1/developer/trace-exporters/:id/agents/:agent_id` | Detach one agent from a trace exporter. |
| `POST /api/v1/developer/slack-apps` | Register an organization-owned shared Slack app. |
| `GET /api/v1/developer/slack-apps` | List shared Slack apps. |
| `GET /api/v1/developer/slack-apps/:id` | Get one shared Slack app. |
| `GET /api/v1/developer/slack-apps/:id/teams` | List installed workspaces and their agent bindings. |
| `PUT /api/v1/developer/slack-apps/:id/teams/:team_id` | Bind a Slack workspace to an agent. |
| `DELETE /api/v1/developer/slack-apps/:id/teams/:team_id` | Remove a workspace binding. |
| `GET /api/v1/developer/slack-apps/:id/install-link` | Create an agent-specific signed install link. |
| `GET /api/v1/developer/slack-apps/:id/teams/:team_id/operators` | List who may approve actions in one customer workspace. |
| `PUT/DELETE /api/v1/developer/slack-apps/:id/teams/:team_id/operators/:slack_user_id` | Add or remove an operator for one customer workspace. |
| `PUT /api/v1/developer/slack-apps/:id/events-webhook` | Send this app's workspace events to one of your webhook endpoints. |

### Create or update

```json
{
  "external_ref": "user_123",
  "agent": { "template": "dental-front-desk", "name": "Front desk" },
  "channels": [{ "type": "imessage" }, { "type": "api" }],
  "webhook_url": "https://partner.example/deployments/events",
  "mcp_connections": [
    { "name": "Backstage", "endpoint": "https://backstage.example.com/mcp", "default_permission": "allow" }
  ],
  "tools": [
    {
      "name": "update_customer_plan",
      "description": "Change a customer's plan.",
      "executionType": "webhook",
      "webhookUrl": "https://partner.example/tools/update_customer_plan",
      "policy": { "approval": "ask", "requiredScopes": ["billing:write"] }
    }
  ]
}
```

A new deployment answers `201`; a repeat of the same `external_ref` answers `200` with
`created: false`. Both carry the same body:

```json
{
  "deployment": {
    "externalRef": "user_123",
    "agent": { "id": "…", "name": "Front desk", "lineNumber": "+1…", "…": "…" },
    "channels": [
      { "type": "imessage", "status": "connected", "phoneNumber": "+1…" },
      { "type": "api", "status": "connected", "id": "…", "detail": { "passthrough": false } }
    ],
    "mcpConnections": [
      { "name": "Backstage", "endpoint": "https://backstage.example.com/mcp", "kind": "mcp",
        "authMode": "public", "headerNames": [], "status": "connected", "lastError": null,
        "defaultPermission": "allow" }
    ],
    "missingSecrets": []
  },
  "created": true,
  "channels": [
    { "type": "imessage", "status": "connected", "phoneNumber": "+1…" },
    { "type": "api", "status": "connected", "id": "…", "detail": { "passthrough": false } }
  ]
}
```

`agent` is either a template — `{ "template": "<id>", "name"?: "…", "features"?: { "auto": true } }`, see
`list_agent_templates` below — or an inline spec with `name`, `model`, `system_prompt`,
`max_steps` (1–50), `history_limit` (1–200), `features`, `harness` (`flue`, `hermes` or
`external`), `harness_config` and `turn_deadline_ms` — the wall-clock budget of one turn, 30 000–900 000 ms; past it the agent
stops calling tools and answers with what it has. Omit it for the platform default
(5 minutes); `null` clears an earlier value.

New agents start with Maru on unless `features.auto` is `false`.
For inline agents, `model: 'keiki:maru'` (or the deprecated `'keiki:frida'` and `'keiki:auto'` aliases) enables Maru
and preserves the stored concrete model; on creation it uses the platform default concrete model.
A Maru model ID turns Maru on even if `features.auto` is `false`. A concrete model updates the
stored model and leaves Maru to `features.auto`: unchanged when the request omits it. A template redeploy changes no other feature; an inline
spec's `features` replaces the stored ones except Maru.

With `harness: "external"` your own service runs the model loop
([External harness](/docs/external-harness)). `harness_config` says where its turns go:
`{ "mode": "push", "dispatchUrl": "https://…" }` posts each turn to a public HTTPS URL, and
`{ "mode": "inbox" }` queues turns for you to pull. It requires `harness: "external"` in the same
request; omit it to keep the current one. The deployment's `agent` reports `harness` and
`dispatch: { mode, dispatchUrl }`. External agents receive direct tools by default;
include `toolMode: "codemode"` in `harness_config` to opt into
[external harness Code Mode](/docs/external-harness-codemode) when the Worker is configured.
Unset the option or use `"direct"` to switch back.

On an update, only the fields you send change. A template is applied once, when the agent is
first created; later requests leave a customised agent alone.

`webhook_url` is optional. Omit it to keep the current value, send `null` to clear it. It
must be a public `https://` URL: `http://`, `localhost`, loopback, private and link-local
addresses are rejected with `400`, and an invalid URL leaves the agent untouched.

`tools` is optional. When present, including as an empty array, it replaces the deployment's
developer tools: listed tools are enabled or upserted, while unlisted deployment tools are
disabled. Tools authored in the dashboard are left enabled. Omitting `tools` leaves the
current developer tools unchanged. Each tool may declare the same `policy` used by
`POST /api/v1/developer/tools`.

| `tools` field | |
| --- | --- |
| `name`, `description` | required |
| `executionType` | `webhook` or `code` |
| `webhookUrl` / `code` | required for the matching execution type |
| `inputSchema`, `timeout` | optional |
| `policy` | optional governed-action policy |

### Channels

Channels are additive: each request connects the channels it lists and leaves the ones it
does not list alone. A channel that is already connected is reported as `skipped`, and its
credentials are not rotated.

| `type` | Fields |
| --- | --- |
| `imessage` | optional `lines` (1–10, default 1): lines the agent should hold at least. A redeploy buys only the missing ones and never releases a held line. You never name an outgoing number: replies use the line the person texted, and an agent with several lines needs a `line` for conversations that have none (see the notice API). |
| `telegram` | `bot_token` |
| `whatsapp` | `access_token`, `phone_number_id`, `app_secret`, `verify_token`, optional `waba_id` |
| `slack` | `bot_token`, `signing_secret`, optional `client_id`, `client_secret`, `ref` |
| `agentmail` | `region`, `mode` (`create` or `existing`), optional `inbox_id` (required when `mode` is `existing`), `username`, `domain` |
| `api` | optional `passthrough` (boolean) — turns on the [API gateway](/docs/agent-api.md) |

To give an agent several identities of one type (two Slack apps, two Telegram bots), add a stable `ref` to each, e.g. `{ "type": "slack", "ref": "sales-app", ... }`. A redeploy skips each ref the agent already has and connects the rest. Without `ref`, a type is skipped once the agent has any identity of it. `ref` is 1–64 letters, digits, `.`, `_` or `-`, and is not accepted for `imessage`, `api` or `agentmail`.

## Slack: one app for many customer workspaces

Create one Slack app from the platform's manifest, turn on public distribution in
Slack's app settings, and register its bot token, signing secret, OAuth client ID and
client secret once with `POST /api/v1/developer/slack-apps`. The pasted-token workspace
is recorded as an install but starts unbound. Each customer workspace can then route to
its own agent. The full walkthrough is in
[One Slack app for many customer workspaces](/docs/slack-customer-workspaces.md).

Bind a known workspace directly with `PUT
/api/v1/developer/slack-apps/:id/teams/:team_id`, sending exactly one of `agent_id` or
`external_ref`. Or create a signed link for an agent:

```http
GET /api/v1/developer/slack-apps/A123/install-link?external_ref=user_123&team_id=T456
Authorization: Bearer <key>
```

The returned URL can be sent to the customer to install the app. Add `team_id` when the
target workspace is known; without it, the customer can choose a workspace and the
callback binds that workspace to the agent in the link.

**Security:** anyone holding an unpinned install link can connect their workspace to
that agent, so pin `team_id` when you know it. Links do not expire; rotating the Slack
app's signing secret revokes existing links. A link never takes over a workspace that
is already bound. Rebinding a workspace moves future messages to the new agent; pending
approval actions and tracked Slack threads for the old route are retired.

**Who approves actions in a customer workspace:** that workspace's own Slack admins and
owners, the person who installed the app there, and anyone you list with `PUT
…/teams/:team_id/operators/:slack_user_id`. Your organization's owners and admins (matched
by Slack email) can approve everywhere. The app-wide operator list from the dashboard
counts only in your own workspace, because Slack member ids are unique per workspace.
An agent's escalations can only go to a workspace bound to that agent or to your own
workspace (`home_team_id` on the app).

**Workspace events:** send `{ "webhook_id": "<id>" }` to `PUT
/api/v1/developer/slack-apps/:id/events-webhook` (the endpoint must be one of your
organization's webhooks; `null` stops events). Each event is a JSON `POST`:

| `type` | When | Extra fields |
| --- | --- | --- |
| `slack.installed` | A workspace finishes installing the app (including a reinstall). | `teamId`, `enterpriseId`, `workspaceName` |
| `slack.uninstalled` | Slack reports `app_uninstalled` for a workspace. | `teamId` |
| `slack.unbound_message` | Someone addresses the app in a workspace with no agent bound. Sent at most once an hour per workspace. | `teamId`, `channelId`, `userId` |

Every event also carries `orgId`, `slackApp: { id, appId }` and `occurredAt`. Delivery
is one attempt with no retry, so treat `GET …/teams` as the source of truth.

Deployments can also reference the shared app directly:

```json
{
  "external_ref": "user_123",
  "agent": { "template": "dental-front-desk" },
  "channels": [{ "type": "slack", "app": "A123", "team_id": "T456" }]
}
```

Omit `team_id` to return an agent-specific install URL without binding a workspace yet.
`app` cannot be combined with `bot_token` or `signing_secret`, and shared app entries do
not accept `ref`.

`api` is the exception to "already connected is skipped": there is nothing to rotate, so
repeating it is how you change `passthrough` (the caller owns the prompt and tools, see
[passthrough mode](/docs/agent-api.md#passthrough-mode); off by default). Its result carries the current value
in `detail.passthrough`. Callers reach the gateway with your organization's developer key and
identify the agent by name — see [agent-api.md](/docs/agent-api.md); each conversation there is
identified by the `x-conversation-id` header, which is also what a later
[`PUT /mcp-senders`](#per-sender-mcp-credentials) keys the conversation's own MCP headers by.

Each channel gets its own result with `status` of `connected`, `needs_payment`, `error` or
`skipped`. A channel failure — a bad bot token, say — is reported in that channel's result
and does not undo the agent or the other channels. Credentials you send are never returned.

### MCP connections

`mcp_connections` is the agent's whole list of MCP servers and OpenAPI specs — the same list
the dashboard's "Global MCP" page edits — up to ten, keyed by `name`:

| Field | |
| --- | --- |
| `name` | required; the `source` a later `PUT /mcp-senders` refers to |
| `endpoint` | required; a public `http(s)` URL — the MCP server, or the OpenAPI spec for `kind: "openapi"` |
| `kind` | `mcp` (default) or `openapi` |
| `auth_mode` | `public` (default), `headers` or `oauth` |
| `headers` | agent-wide headers. For `auth_mode: "headers"` they are the credential and required when the connection is new; on any other MCP connection they are custom headers sent with every request (no `Authorization` under `oauth`, and none for an OpenAPI spec). Omit later to keep the stored values |
| `icon_url` | optional |
| `default_permission` | what the agent may do with a tool that has no explicit permission: `allow` (default), `ask` (a human approves each call) or `deny` |

Header values may use `{{secret.NAME}}` to reference an organization developer secret saved with
`PUT /secrets/:name` through [Keiki Code Mode](/docs/mcp-codemode). The secret must exist and must not be host-bound. The template is
stored with the connection and the secret value is resolved server-side when the connection
is registered; unsupported `{{...}}` placeholders are rejected.

The list is declarative: a name that is already on the agent is updated (and reconnected
only when its endpoint, kind, auth mode or headers changed), a name not in the list is
removed, and an omitted `mcp_connections` field leaves the connections alone — like `agent`,
send it only when you mean to change it. Every connection is connected before the request
answers; the response's `deployment.mcpConnections` shows each one's `status`
(`connected`, `connected_no_tools`, `needs_auth`, `error` with `lastError`) and header
*names*, never values. Every request to an MCP server carries `User-Agent: Keiki/1.0
(+https://onkeiki.com)` unless the connection sets its own `User-Agent`; headers the
transport sets itself (`Host`, `Content-Type`, `Accept`, `Mcp-Session-Id`, …) are rejected.
Before a new or changed MCP connection is saved, Keiki probes it: the endpoint must answer
MCP, accept the chosen `auth_mode`, and for `oauth` publish authorization-server metadata.
A connection that fails is refused with `422` and nothing in the request is saved: an
existing agent is probed before its settings change, and a new agent is removed again. A server
that accepts no OAuth client Keiki can register is saved as `needs_auth`, and you can add
an OAuth app you registered with it. Each connection's last probe is in `readiness`
(`checks[]` of `id`, `status` `pass`/`warn`/`fail`, `code` and `detail`).
A connection that passes the probe but then fails to connect is still saved, with `status`
`error` and its `lastError`. The agent needs the
`sandbox` and `mcp` features (`agent.features`) — the request is a `400` otherwise.

Which credential a connection is called with is a separate choice from defining it:

- **One credential for the whole agent** — `auth_mode: "headers"` with `headers` here. Every
  conversation, on every channel, calls the source the same way.
- **One credential per end user** — define the connection here as `public` (or leave it out
  entirely and let the first `PUT /mcp-senders` create it), then set each user's headers
  through [`PUT /mcp-senders`](#per-sender-mcp-credentials), keyed by the Slack user or,
  on the API gateway, by the conversation's `x-conversation-id`. That call works at any
  time — right after this deployment request, or when the user links their account weeks
  later — and is the only way headers reach an MCP call on a user's behalf: the gateway
  never forwards headers from the chat request itself.

### Billing

Deployments bill your organization's existing plan; there is no per-user billing to set up.
A sandbox organization that requests channels receives `402` with `code: "plan_required"`
before any agent is created. If billing can't confirm the plan right now, the request gets
`503` with `code: "billing_unavailable"` instead, also before any agent is created; retry it. A channel that needs a payment checkout answers
`status: "needs_payment"` with a `checkoutUrl`, while the deployment request itself still
succeeds. An iMessage line is a recurring add-on; deleting the deployment (or its last
dedicated line) cancels the add-on before the number is released, and a billing failure
keeps the deployment rather than leaving you paying for a line you no longer have.

### Read and delete

`GET` returns the same `deployment` object as a create, without any provider credentials.
`DELETE` disconnects every channel, releases an iMessage line, deletes the agent's sandboxes
and removes the agent; it answers `{ "ok": true }`, and `404` once the deployment is gone.
Both answer `404` for an `external_ref` that belongs to another organization. Writes to one
`external_ref` (create, update, delete, channel disconnect) run one at a time: a request waits up to two minutes
for the one before it and answers `409` if that one is still running.

`DELETE /deployments/:external_ref/channels/:type` disconnects one channel and leaves the rest
of the deployment alone. For a gateway channel (`telegram`, `agentmail`, `whatsapp`, `slack`,
…) it disconnects the identity with the `?ref=` you gave it, or the one without a ref. For
`imessage` it releases the line in `?phone_number=`, or every line the agent holds without
one, cancelling the line add-on first. It answers `{ "ok": true, "detached": <count> }`; a
count of `0` means nothing matched. Shared Slack app bindings are removed through
`/slack-apps/:id/teams/:team_id` instead.

## Over MCP

The same operations are exposed as tools in [Keiki Code Mode](/docs/mcp-codemode) for owner and admin
sessions of the organization (`keiki.deploy_agent(...)` and so on): `deploy_agent` (same body as the `POST`), `get_deployment`,
`delete_deployment`, `list_agent_templates` and `list_channel_types`. `deploy_agent` is
marked destructive because an `imessage` channel can purchase a line.

## Example

`examples/partner-deploy/deploy.ts` in the repository is a complete script: set
`KEIKI_API_KEY` and `KEIKI_BASE_URL`, then `bun run deploy.ts`. The OpenAPI document served
by the platform describes every field.

### Trace export

Trace exporters are created and configured through [Keiki Code Mode](/docs/mcp-codemode) or the API. Use an
org-wide API key with `trace_exporters:read` or `trace_exporters:write` to list them and
find the exporter `id`; attaching and detaching require `trace_exporters:write`. Agent-bound
keys are not accepted, and `*` grants both operations.

After deploying an agent, attach it with its `external_ref`:

```http
POST /api/v1/developer/trace-exporters/<exporter-id>/agents
Authorization: Bearer <key>
Content-Type: application/json

{"external_ref":"user_123"}
```

The body can instead contain `{"agent_id":"<agent-id>"}`. The operation is additive and
idempotent: it does not replace the exporter's name, format, endpoint, headers, or other
attached agents. `GET /api/v1/developer/trace-exporters` returns exporter metadata and
header names only; secret header values are never returned.

Saving the exporter in Settings preserves agents attached through this API while the form was open.

Detach just that agent with
`DELETE /api/v1/developer/trace-exporters/<exporter-id>/agents/<agent-id>`. Detaching an
agent that was not attached succeeds without changing other agents. A malformed attach body
returns `400`; an exporter outside the organization returns `404 Trace exporter not found`,
and an unknown deployment or agent returns `404 Agent not found`.

## Per-sender MCP credentials

When one of the deployment's MCP connections authorizes each end user separately, the
partner's backend can set the headers the agent calls it with on behalf of one sender: a
Slack user (keyed by the Slack team and user), or an API-gateway conversation (keyed by the
`conversation_id` the partner's client sends on its OpenAI/Anthropic-compatible calls — the
only end-user identity the gateway has, and one the partner already maps to a user of their
own). The credential is always scoped to the connection's name, and the agent is always the
deployment's own.

| Endpoint | What it does |
| --- | --- |
| `PUT /api/v1/developer/deployments/:external_ref/mcp-senders` | Set or replace one sender's headers. |
| `DELETE /api/v1/developer/deployments/:external_ref/mcp-senders?source=…&channel=slack&team_id=…&user_id=…` | Revoke a Slack sender's. |
| `DELETE /api/v1/developer/deployments/:external_ref/mcp-senders?source=…&channel=api&conversation_id=…` | Revoke an API conversation's. |
| `GET /api/v1/developer/deployments/:external_ref/mcp-senders` | List entries (header names only, never values). |

```json
{
  "source": "Backstage",
  "channel": "slack",
  "team_id": "T_ACME",
  "user_id": "U_CMO",
  "headers": { "Authorization": "Bearer <token issued to U_CMO>" }
}
```

```json
{
  "source": "Backstage",
  "channel": "api",
  "conversation_id": "conv_8f2a",
  "headers": { "Authorization": "Bearer <token issued to the user behind conv_8f2a>" }
}
```

The `conversation_id` is the value of the `x-conversation-id` header the partner's client
sends on its OpenAI- or Anthropic-compatible calls (see [agent-api.md](/docs/agent-api.md#conversations)),
so the partner chooses it and already knows which of their users it stands for — the natural
choice is one id per user, or per user session, minted by the partner's backend. When the
client did not send one, the platform minted a UUID and returned it in the response's
`x-conversation-id` header; the partner must keep sending that id for the entry to apply to
the user's later calls. `GET …/mcp-senders` lists the ids that already hold an entry.

If the deployment has no MCP connection named `source` yet, the `PUT` can create it: add a
`connection` object with the connection's `endpoint` (and `kind: "openapi"` when it is an
OpenAPI spec URL rather than an MCP server; `icon_url` is optional). The connection is
created public — it holds no agent-wide credential, since every credential to it belongs to a
sender — and connected before the sender's headers are stored; the response says whether it
was created (`{ "ok": true, "created": true }`). Without `connection`, an unknown `source` is
a `404` and nothing is stored. A `connection` for a `source` that already exists is ignored.
A connection that cannot be reached is a `502`, is not kept, and nothing is stored — fix the
endpoint and retry; the deployment's ten-connection limit applies (`400`), as does one
connection per endpoint (`409` when another name already points at it).

```json
{
  "source": "Backstage",
  "channel": "api",
  "conversation_id": "conv_8f2a",
  "connection": { "endpoint": "https://backstage.example.com/mcp" },
  "headers": { "Authorization": "Bearer <token issued to the user behind conv_8f2a>" }
}
```

Once any sender of a connection has an entry, every Slack turn runs its MCP calls on a
daemon that belongs to the message's author: that connection is called with the author's
headers, or with none when they have no entry (so the server's own `401` is what the agent
sees; a server that refuses to even connect unauthenticated is simply absent for that
sender), while the deployment's other connections keep their agent-wide credentials. A
shared thread never shares a credential, and the model cannot read, set or pick one — the
sender comes from the Slack event, not from the conversation. A Slack turn the event does not
attribute to a user runs as a sender with no entry, never with the agent's own credentials.
OAuth-authorized connections are not available on those turns.

API-gateway turns behave the same way, with the conversation in the user's place: every call
of a conversation runs on that conversation's own daemon, under the headers stored for its
`conversation_id` or none, and the id comes from the request the platform authenticated, not
from the model. A conversation with no entry reaches the source with no credential, so the
source's own `401` is what tells the agent to have the user link their account. As on Slack,
the headers never appear in tool arguments, prompts or traces.

Typical Backstage flow: a user's first call returns the server's `401`/connect prompt → the
partner links the account and `PUT`s the bearer → the user's next turn in the same thread
runs under it; `DELETE` revokes it from the next turn on.

## Turn traces

Every turn — answered, failed or abandoned — is one trace, read with
`GET /api/v1/traces/:traceId` (`GET /api/v1/traces?status=error` lists the failed ones; see
[cloud-agents.md](/docs/cloud-agents.md)). The answer is `{ trace, spans }`.

`trace` is the turn: `traceId`, `agentId`, `phone` (the conversation's identity — an
`api:<agent id>:<conversation id>` string for a gateway conversation, the Slack thread for
Slack, a phone number for SMS), `startedAt`, `endedAt`, `durationMs`, `model`, `tokensIn`,
`tokensOut`, `totalSteps`, `costUsd`, `status` and `metadata`. `status` is `running` while
the turn is live, `completed` when it answered, `error` when it did not; on an `error` trace
the top-level `error` string says why. The `metadata` carries `harness` (`flue` or `hermes`),
`channel`, the flat channel identifiers and the inbound text; a passthrough gateway turn adds
`passthrough: true`, a turn that continued a parked one adds `resumedFromTraceId` and
`resumedAtStep`.

- **API gateway** — `metadata.channel` is `api`; the conversation id is the last segment of
  `phone`, the same value as the request's `x-conversation-id` and the `conversation_id` of a
  [`PUT /mcp-senders`](#per-sender-mcp-credentials). A conversation is one trace per request:
  a client-tool round trip (the turn suspends on your tools, you answer with `tool_results`)
  is a new trace pointing back through `resumedFromTraceId`.
- **Slack** — `metadata.slack` is `{ teamId, channelId, threadTs, requesterUserId,
  inboundText, messageTs }` — the requester being the Slack user the event attributed the
  message to (`null` when it named none), and `messageTs` the `ts` of the last inbound
  message. The same values are also present as flat fields (`teamId`, `channelId`, `threadTs`,
  `userId`, `inboundText`, `messageId`). When Slack returned one, `metadata.senderDisplayName`
  is the author's display name (falling back to real name, then username); it is absent otherwise
  and on turns the platform starts itself (loops, notices).
  Trace exporters carry it as `keiki.sender_display_name` on the OTLP root span and as
  `trace.senderDisplayName` in JSON format.

`spans` are the turn's steps, each with `name`, `kind` (`llm`, `tool`, `retrieval`,
`generation` or `internal`), `parentSpanId`, `startedAt`, `durationMs`, `status`, `input`,
`output`, `metadata` and, on a failed span, `error`. A model call is an `llm` span named
`chat_completion_step_<n>`; each tool the model called in that step is a `tool` span named
`tool:<tool name>` with the arguments as input, the result as output and
`metadata.{toolName, toolCallId, step}`; the platform's own decisions are `internal` spans
(`suspended_on_client_tools`, `all_tool_calls_failed`, `final_answer_after_max_steps`, …).
Payloads over 64 kB are shortened evenly and wrapped as `{ "…": <bytes>, value }`, so keys
and shape survive; `metadata` past 32 kB is shortened the same way. Nothing a partner
supplied as a credential — channel tokens, agent-wide MCP headers, per-sender MCP headers — is
ever written to a span or the trace's metadata.

### Reading a failed turn

A turn fails in one of three ways, and each reads differently:

| What happened | `trace.status` / `trace.error` | Spans |
| --- | --- | --- |
| The turn threw — the model call failed, a deadline passed, the client aborted | `error`, the exception (an abort is a one-line message, other failures carry a stack) | the last span is the one that was running; earlier ones are complete |
| The process running the turn died | `error`, "The process running this turn stopped before it finished" (set once the process's liveness lease, renewed every 20 s, has lapsed) | every span still `running` is closed as `error` with the same message |
| A tool failed but the turn went on | `completed` | the `tool:<name>` span is `status: error` with `error` set; the model saw that error as the tool's result and answered around it |

An abandoned trace keeps its error, status, end time and duration even if its original
process later reports completion. That late report is stored in `metadata.lateEnd`
(`status`, `stopReason`, `error`, `at`); token, step and cost totals still reflect the
reported work.

So a `completed` trace with failed `tool:` spans is a turn the agent recovered from, an
`error` trace is one the caller saw fail (a `500` on the gateway, no reply on Slack). The
`internal` spans between the two tell you which policy ended it: `all_tool_calls_failed`
and `stopped_on_repeated_tool_failure` are `error`, `final_answer_after_max_steps` is the
model being asked to wrap up, `stopped_on_repeated_delivery` is a turn that kept sending
messages with nothing in between, and `stopped_on_empty_reply` is the model sending an empty
message — it chose to say nothing, so nothing is sent and the turn ends there. A turn cut off
by its step budget is only asked for a closing answer when every message it sent went out
before it did any work (an "on it"); once it has sent a message after working, that message
is its answer.

### MCP call spans

Every `mcp_execute` / `mcp_resume` call is a `tool:mcp_execute` / `tool:mcp_resume` span
whose input is the code the model ran and whose output is what came back. Beneath it, each call the code made to a connected
source is its own child `tool` span, named `mcp:<tool path>` (for example
`mcp:crm.user.default.create`), with `metadata.toolName`, the call's arguments as input,
its result as output, the daemon's own start time and duration, and `status: error` plus a
message when the source rejected it — so a `401` from a sender who has no credential shows
up as one failed child of an otherwise normal step. Arguments and results larger than 8 000
characters of JSON are truncated; headers are never part of either.
