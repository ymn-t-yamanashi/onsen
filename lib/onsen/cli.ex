defmodule Onsen.CLI do
  @moduledoc false

  def main(args) do
    {opts, _argv, _invalid} = OptionParser.parse(args, strict: [url: :string, raw: :boolean])
    url = opts[:url] || Onsen.Crowd.source_url()
    raw? = opts[:raw] || false

    case Onsen.Crowd.fetch_latest_mens_status(url) do
      {:ok, row} ->
        IO.puts("男湯: #{row.status}")

        if row.observed_at do
          IO.puts("更新: #{DateTime.to_string(row.observed_at)}")
        end

        if raw? do
          IO.puts("抽出元: #{row.snippet}")
        end

      {:error, reason} ->
        IO.puts(:stderr, "混雑情報の取得に失敗しました: #{inspect(reason)}")
        System.halt(1)
    end
  end
end
