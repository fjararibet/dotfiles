# Run by Home Manager through writeShellApplication (bash -euo pipefail).
settings="$HOME/.pi/agent/settings.json"
if [[ -L "$settings" ]]; then
  echo "Not replacing symlink: $settings" >&2
  exit 1
fi

umask 077
mkdir -p "$(dirname "$settings")"
tmp=$(mktemp "$settings.XXXXXX")
trap 'rm -f "$tmp"' EXIT

# Emit nothing if already enabled, so even the original formatting is kept.
input="$settings"
[[ -e "$settings" ]] || input=/dev/null
jq -s --arg input "$input" '
  (if $input == "/dev/null" then {}
   elif length == 1 and (.[0] | type) == "object" then .[0]
   else error("expected one settings object") end)
  | . as $before
  | .defaultTools |= (
      if . == null then ["+codemode"]
      elif type != "array" or any(.[]; type != "string") then error("invalid defaultTools")
      elif length == 0 then ["codemode"]
      elif all(.[]; test("^[+-]")) then
        map(select(. != "-codemode")) | if index("+codemode") then . else . + ["+codemode"] end
      else
        map(select(. != "-codemode")) | if index("codemode") or index("+codemode") then . else . + ["codemode"] end
      end)
  | select(. != $before)
' "$input" > "$tmp"
if [[ -s "$tmp" ]]; then
  mv "$tmp" "$settings"
fi
