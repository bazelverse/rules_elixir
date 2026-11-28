#! /usr/bin/env bash
set -exo pipefail

if [[ -n "$ERLANG_RELEASE_TAR_SHORT_PATH" ]]; then
    mkdir -p $(dirname "$OTP_INSTALL_PATH")
    if mkdir "$OTP_INSTALL_PATH"; then
        tar --extract \
            --directory "$OTP_INSTALL_PATH" \
            --file "$ERLANG_RELEASE_TAR_SHORT_PATH"
    fi
fi

PATH="$ELIXIR_HOME/bin:$ERLANG_HOME/bin:$PATH"

beam=$(find -L . -name Elixir.Basic.beam | head -n 1)
test -n "$beam"

elixir -e '
chunk = fn beam, id ->
  {:ok, _module, chunks} = :beam_lib.all_chunks(String.to_charlist(beam))
  {_, data} = List.keyfind!(chunks, id, 0)
  :erlang.binary_to_term(data)
end

beam = hd(System.argv())

{:debug_info_v1, _, {:elixir_v1, %{file: file}, _}} = chunk.(beam, ~c"Dbgi")
if Path.type(to_string(file)) != :relative, do: raise("absolute path in Dbgi: #{file}")

case chunk.(beam, ~c"Docs") do
  {:docs_v1, _, _, _, _, %{source_path: path}, _} ->
    if Path.type(to_string(path)) != :relative, do: raise("absolute path in Docs: #{path}")

  _ ->
    :ok
end

{:ok, {_, [compile_info: info]}} = :beam_lib.chunks(String.to_charlist(beam), [:compile_info])
if Keyword.has_key?(info, :source), do: raise("source in CInf: #{info[:source]}")
' "$beam"
