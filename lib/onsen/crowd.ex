defmodule Onsen.Crowd do
  @moduledoc """
  Fetches and extracts the latest men's bath crowd status from the target page.
  """

  @source_url "https://onsen.nifty.com/shimizu-shizuoka-onsen/onsen006015/"

  @status_map %{
    1 => "空いています",
    2 => "普通",
    3 => "やや混雑",
    4 => "混雑",
    5 => "大変混雑"
  }

  @spec source_url() :: String.t()
  def source_url, do: @source_url

  @spec fetch_latest_mens_status(String.t()) ::
          {:ok, %{status: String.t(), observed_at: DateTime.t() | nil, snippet: String.t()}}
          | {:error, term()}
  def fetch_latest_mens_status(url \\ @source_url) do
    with {:ok, token} <- fetch_token(url),
         {:ok, json} <- fetch_congestion_json(url, token),
         {:ok, mens} <- extract_mens_row(json) do
      {:ok,
       %{
         status: Map.get(@status_map, mens.congestion, "不明"),
         observed_at: fetch_observed_at(url),
         snippet: "#{mens.name}(#{mens.area_code}): congestion=#{mens.congestion}"
       }}
    end
  end

  defp fetch_token(url) do
    with {:ok, onsen_id} <- extract_onsen_id(url),
         {:ok, read_js} <- fetch_text("https://onsen.nifty.com/congestion/#{onsen_id}/read.js"),
         [_, token] <- Regex.run(~r/appId:\s*'([^']+)'/, read_js) do
      {:ok, token}
    else
      _ -> {:error, :token_not_found}
    end
  end

  defp extract_onsen_id(url) do
    case Regex.run(~r/(onsen\d+)/, url) do
      [_, onsen_id] -> {:ok, onsen_id}
      _ -> {:error, :onsen_id_not_found}
    end
  end

  defp fetch_congestion_json(url, token) do
    domain = URI.parse(url).host || "onsen.nifty.com"

    endpoint =
      "https://comieru.secureinc.co.jp/api/v1/congestion?token=#{URI.encode_www_form(token)}&domain=#{URI.encode_www_form(domain)}"

    fetch_text(endpoint)
  end

  defp extract_mens_row(json) do
    rows =
      Regex.scan(~r/\{[^{}]*\}/, json)
      |> Enum.map(fn [obj] ->
        %{
          area_code: extract_string(obj, "area_code"),
          name: obj |> extract_string("name") |> unicode_unescape(),
          congestion: extract_int(obj, "congestion")
        }
      end)
      |> Enum.filter(&(&1.area_code && &1.congestion))

    case Enum.find(rows, &mens_row?/1) do
      nil -> {:error, :mens_status_not_found}
      row -> {:ok, row}
    end
  end

  defp mens_row?(row) do
    code = String.downcase(row.area_code || "")
    name = row.name || ""
    String.contains?(code, "men") || String.contains?(name, "男")
  end

  defp fetch_observed_at(url) do
    with {:ok, html} <- fetch_text(url),
         [_, y, m, d, hh, mm] <-
           Regex.run(~r/(\d{4})\/(\d{1,2})\/(\d{1,2}).*?(\d{1,2}):(\d{2})更新/u, html),
         {:ok, dt, _} <- DateTime.from_iso8601(iso8601(y, m, d, hh, mm)) do
      dt
    else
      _ -> nil
    end
  end

  defp fetch_text(url) do
    args = ["-fsSL", "--max-time", "20", url]

    case System.cmd("curl", args, stderr_to_stdout: true) do
      {body, 0} when is_binary(body) -> {:ok, decode_body(body)}
      {error_output, exit_code} -> {:error, {:request_failed, exit_code, String.trim(error_output)}}
    end
  end

  defp decode_body(body) do
    if String.valid?(body) do
      body
    else
      :unicode.characters_to_binary(body, :latin1, :utf8)
    end
  end

  defp extract_string(text, key) do
    case Regex.run(~r/"#{key}":"([^"]*)"/, text) do
      [_, value] -> value
      _ -> nil
    end
  end

  defp extract_int(text, key) do
    case Regex.run(~r/"#{key}":(\d+)/, text) do
      [_, value] -> String.to_integer(value)
      _ -> nil
    end
  end

  defp unicode_unescape(nil), do: nil

  defp unicode_unescape(text) do
    Regex.replace(~r/\\u([0-9a-fA-F]{4})/, text, fn _all, hex ->
      {cp, ""} = Integer.parse(hex, 16)
      <<cp::utf8>>
    end)
  end

  defp iso8601(y, m, d, hh, mm) do
    "#{pad4(y)}-#{pad2(m)}-#{pad2(d)}T#{pad2(hh)}:#{pad2(mm)}:00Z"
  end

  defp pad2(n) when is_integer(n), do: n |> Integer.to_string() |> String.pad_leading(2, "0")
  defp pad2(n) when is_binary(n), do: n |> String.trim() |> String.pad_leading(2, "0")

  defp pad4(n) when is_integer(n), do: n |> Integer.to_string() |> String.pad_leading(4, "0")
  defp pad4(n) when is_binary(n), do: n |> String.trim() |> String.pad_leading(4, "0")
end
