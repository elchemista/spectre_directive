defmodule SpectreDirective.PassiveInstallationTest do
  use ExUnit.Case, async: true
  alias Spectre.Server

  defmodule Stack do
    use Spectre.Stack
    install(Spectre.Directive)
  end

  defmodule RootServer do
    use Spectre.Server
    def handle_flow({:root, :echo}, input, ctx), do: respond(ctx, input.text)
  end

  defmodule Agent do
    use Spectre.Agent, stack: Stack, server: RootServer
    router(strategies: [:regex])

    flow :root do
      on(:echo, regex: ~r/^hello/)
    end
  end

  test "a passive installation leaves ordinary turns with their AgentServer" do
    root = start_supervised!({Server, agent: Agent, consumer: self()})

    for message <- ["hello one", "hello two"] do
      assert {:ok, id} = Server.input(root, message)
      assert_receive {Server, ^root, {:response, ^id, ^message, _}}, 2_000
    end

    assert {:ok, []} = Server.activities(root)
  end
end
