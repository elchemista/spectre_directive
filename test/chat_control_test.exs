defmodule Spectre.Directive.ChatControlTest do
  use ExUnit.Case, async: true
  alias Spectre.Directive.Chat

  test "a fixed installation skips idle inference and rejects a model's start or edit decision" do
    input = Spectre.Input.new("nuova missione")
    opts = [installation: :editor, allow_new_plans: false]

    assert :cont =
             Chat.interpret(
               input,
               [],
               [],
               Keyword.put(opts, :model, fn _, _ -> flunk("unexpected inference") end)
             )

    entry = %{
      type: {:editor, :mission},
      ref: "work",
      label: "Invoice",
      status: :running,
      revision: 2
    }

    for {decision, expected} <- [
          {%{action: "start", goal: "invent a plan"}, :cont},
          {%{action: "status"}, {:signal, "work", :status, [if_revision: 2]}},
          {%{action: "stop"}, {:cancel, "work", [if_revision: 2]}}
        ] do
      model = fn _, _ -> {:ok, Spectre.JSON.encode!(decision)} end
      assert Chat.interpret(input, [], [entry], Keyword.put(opts, :model, model)) == expected
    end

    edit = fn _, _ ->
      {:ok, Spectre.JSON.encode!(%{action: "edit", ref: "work", change: "replace it"})}
    end

    assert {:reply, _} = Chat.interpret(input, [], [entry], Keyword.put(opts, :model, edit))

    assert {:error, {:invalid_allow_new_plans, :yes}} =
             Spectre.Directive.compile([allow_new_plans: :yes], nil, __ENV__)
  end

  test "the installation defaults to composing scoped missions and a restricted installation can still retry failures" do
    tools = %{"lookup" => {:catalog, :lookup}}
    integration = Spectre.Directive.integration(%{options: [chat: [tools: tools]]})
    {Chat, chat} = Map.fetch!(integration.services, Spectre.Activity.Chat)
    model = fn _, _ -> {:ok, ~s({"action":"start","goal":"Check invoice"})} end
    opts = Keyword.merge(chat, installation: :editor, model: model)
    input = Spectre.Input.new("Check invoice")

    assert {:start, {:editor, :mission}, %{goal: "Check invoice", tools: ^tools}, start_opts} =
             Chat.interpret(input, [], [], opts)

    assert start_opts[:scope] == [{:catalog, :lookup}]
    assert start_opts[:restartable]

    restricted = Spectre.Directive.integration(%{options: [allow_new_plans: false, chat: []]})
    {Chat, chat} = Map.fetch!(restricted.services, Spectre.Activity.Chat)
    model = fn _, _ -> {:ok, ~s({"action":"retry"})} end
    opts = Keyword.merge(chat, installation: :editor, model: model)
    entry = %{type: {:editor, :mission}, ref: "failed", status: :failed, restartable: true}
    assert {:restart, "failed"} = Chat.interpret(input, [], [entry], opts)
    assert :cont = Chat.interpret(input, [], [%{entry | restartable: false}], opts)
  end

  test "edits target one current mission in the selected installation and retain its revision" do
    type = {:editor, :mission}

    entries =
      for {ref, label} <- [{"first", "Documenti"}, {"second", "Archivio"}] do
        %{type: type, ref: ref, label: label, status: :running, revision: 3}
      end

    decide = fn decision ->
      model = fn _prompt, _opts -> {:ok, Spectre.JSON.encode!(decision)} end

      Chat.interpret(Spectre.Input.new("Modifica la missione"), [], entries,
        installation: :editor,
        model: model
      )
    end

    assert {:reply, clarification} = decide.(%{action: "edit", change: "riduci il periodo"})
    assert clarification =~ "first"
    assert clarification =~ "second"

    assert {:signal, "second", {:revise, "riduci il periodo"}, [if_revision: 3]} =
             decide.(%{action: "edit", ref: "second", change: "riduci il periodo"})

    assert {:reply, _} = decide.(%{action: "stop", ref: "unknown"})
  end
end
