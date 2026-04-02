defmodule Mix.Tasks.Onsen.Crowd do
  use Mix.Task

  @shortdoc "温泉ページの男湯混雑状況を表示"

  @moduledoc """
  温泉ページの最新混雑状況（男湯）を表示します。

      mix onsen.crowd
      mix onsen.crowd --url https://onsen.nifty.com/shimizu-shizuoka-onsen/onsen006015/
      mix onsen.crowd --raw
  """

  @impl Mix.Task
  def run(args) do
    Onsen.CLI.main(args)
  end
end
