# Examples

The examples are complete programs that can be run from the repository root.
They use deterministic local functions, so no network service or model API key
is required.

| Example | What it demonstrates | Command |
| --- | --- | --- |
| `agent_server_activity.exs` | Concurrent Directive missions, revision by reference and provider failure reporting | `SPECTRE_PATH=../spectre mix run examples/agent_server_activity.exs` |
| `pure_loop.exs` | Manually driving every pure reducer boundary | `mix run examples/pure_loop.exs` |
| `automatic_runtime.exs` | Supervised automatic reasoner and invocation execution | `mix run examples/automatic_runtime.exs` |
| `dsl_showcase.exs` | Named directives, all authored DSL declarations, policy, and completion callbacks | `mix run examples/dsl_showcase.exs` |
| `spectre_agent.exs` | Spectre Agent questions, repeated replies, a trusted symbolic invocation, and completion | `MIX_ENV=test mix run examples/spectre_agent.exs` |
| `persistent_spectre_agent.exs` | A Store-backed mission resumed by ordinary Spectre turns, including guided confirmation, repeated questions, completion, and return to normal routing | `MIX_ENV=test mix run examples/persistent_spectre_agent.exs` |

The last two examples exercise the retained Agent integration. For a new
AgentServer, start with the Activity example and the
[AgentServer integration guide](../docs/SPECTRE_0_4.md).

## Authored DSL declarations

A module starts with `use Spectre.Directive` and may contain multiple
`directive` blocks. Each block supports:

- `mission` or its alias `objective` for the goal;
- `context`, `success`, `mode`, and `directive_metadata` for mission-level
  configuration;
- zero or more `step` blocks;
- `on_complete` for one trusted callback after successful mission completion.

A step may use `kind`, `flexibility`, `purpose`, `reason`, `prompt`, `expects`,
`done_when`, `risk`, `input`, `metadata`, `policy`, and `invoke`. See
`dsl_showcase.exs` for these declarations together in one runnable flow.

## Spectre Agent integration

In an Agent-local authoring module, call `use Spectre.Agent` before
`use Spectre.Directive`. Directive installs its reasoning integration and
generates `start_directive/2`. A Stack-installed Agent receives the continuity
handler automatically; the second `use` is needed only to author Directive DSL
blocks or generate those convenience functions.

Override `handle_directive({:reason, context}, spectre_context)` for custom
reasoning, or keep the default callback to use the model configured by Spectre.
Resolve every model-generated symbolic invocation in
`handle_directive({:invocation, name}, context)`. Returning an executable
function, behaviour module, or MFA explicitly marks that target as trusted;
unresolved strings are never executed.

The following examples use the earlier Agent turn API. For 0.4.2 run `mix run examples/agent_server_activity.exs`.

- `spectre_agent.exs` keeps one live mission pid; `await_input/2` returns the
  first question and each `reply/3` advances it;
- `persistent_spectre_agent.exs` configures `Spectre.Directive.Store`, starts
  from an Agent route, and resumes every answer through an ordinary
  `Spectre.ask(agent, input, opts)` carrying the same conversation id. Each external message also
  carries a stable turn id; the example retries the completed turn and receives
  the stored reply without advancing the mission twice. Its in-memory Store
  serializes revision checks in one local process; use a transactional Store
  with the same compare-and-swap rule when conversations can run on many nodes.

For event-driven channels around a live mission, use subscriptions and
correlated `respond/3` calls. See the full
[Spectre Agent integration guide](../docs/SPECTRE_AGENT_INTEGRATION.md).
