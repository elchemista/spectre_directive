defmodule Spectre.Directive.ChatControlTest do
  use ExUnit.Case, async: true
  alias Spectre.Directive.Chat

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
