defmodule SpectreDirective.GitHubDistributionTest do
  use ExUnit.Case, async: true

  test "Spectre uses Hex normally and the explicit compatibility path when requested" do
    config = Mix.Project.config()
    assert config[:docs][:source_ref] == "v#{config[:version]}"
    dependency = Enum.find(Keyword.fetch!(config, :deps), &(elem(&1, 0) == :spectre))

    case System.get_env("SPECTRE_PATH") do
      path when is_binary(path) and path != "" ->
        assert {:spectre, opts} = dependency
        assert opts[:path] == Path.expand(path, File.cwd!())
        assert opts[:override]

      _unset ->
        assert dependency == {:spectre, "~> 0.5.0"}
    end

    assert config[:package][:licenses] == ["Apache-2.0"]
    assert "docs" in config[:package][:files]
    assert "priv" in config[:package][:files]
    refute "test" in config[:package][:files]
  end
end
