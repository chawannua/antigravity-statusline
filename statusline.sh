#!/usr/bin/env bash
# Antigravity (agy) Statusline — macOS/Linux, same look as https://github.com/chawannua/claude-statusline
# Reads Antigravity CLI's status JSON on stdin and prints two lines.

input=$(cat)
[ -z "${input//[[:space:]]/}" ] && exit 0

# Extract every field in one jq pass (unit separator keeps empty fields intact)
IFS=$'\x1f' read -r MODEL EFFORT PARAM WORKDIR SESSION COST ADDED REMOVED \
  CTX_PCT IN_TOK MAX_TOK H5_PCT H5_RESET D7_PCT D7_RESET VERSION DURATION_MS \
  MAX_MODE TRANSCRIPT < <(
  printf '%s' "$input" | jq -r --argjson now "$(date +%s)" '
    def ps_bool: (. != null) and (. != false) and (. != 0) and (. != "") and (. != []);
    def clean_str: if . == null then "" else (tostring | gsub("[\\r\\n]+"; " ")) end;
    def clamp(lo; hi): if . < lo then lo elif . > hi then hi else . end;
    def round1: (((. * 10) | round) / 10) | if . == 0 then 0 else . end;
    def pct_level: if . >= 85 then 2 elif . >= 65 then 1 else 0 end;
    def parse_iso:
      if type != "string" then 0
      elif test("^[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]+)?(Z|z|[+-][0-9]{2}:?[0-9]{2})?$") then
        try (
          capture("^(?<dt>[0-9]{4}-[0-9]{2}-[0-9]{2}[T ][0-9]{2}:[0-9]{2}:[0-9]{2})(?:\\.[0-9]+)?(?<tz>Z|z|[+-][0-9]{2}:?[0-9]{2})?$") as $m
          | ($m.dt | gsub(" "; "T") | strptime("%Y-%m-%dT%H:%M:%S") | mktime) as $base
          | (if ($m.tz // "" | test("^[+-]")) then
               ($m.tz | capture("^(?<sign>[+-])(?<hh>[0-9]{2}):?(?<mm>[0-9]{2})$")) as $t
               | (($t.hh | tonumber) * 3600 + ($t.mm | tonumber) * 60) * (if $t.sign == "-" then -1 else 1 end)
             else 0 end) as $off
          | ($base - $off)
        ) catch 0
      else 0
      end;
    def bucket_disabled:
      if type == "object" then (.disabled == true) else false end;
    def pick_5h($q; $rl):
      if ($q["gemini-5h"] | ps_bool) then $q["gemini-5h"]
      elif ($q["3p-5h"] | ps_bool) and (($q["3p-5h"] | bucket_disabled) | not) then $q["3p-5h"]
      elif ($rl.five_hour | ps_bool) then $rl.five_hour
      elif ($q.five_hour | ps_bool) then $q.five_hour
      else null end;
    def pick_7d($q; $rl):
      if ($q["gemini-weekly"] | ps_bool) then $q["gemini-weekly"]
      elif ($q["3p-weekly"] | ps_bool) and (($q["3p-weekly"] | bucket_disabled) | not) then $q["3p-weekly"]
      elif ($q.seven_day | ps_bool) then $q.seven_day
      elif ($rl.seven_day | ps_bool) then $rl.seven_day
      elif (.weekly_limit != null) then .weekly_limit
      else null end;
    def bucket($now):
      if type == "number" then {pct: ., reset: ""}
      elif type == "object" and .disabled != true then
        { pct: (if .used_percentage != null then (try (.used_percentage | tonumber) catch 0)
                elif .remaining_fraction != null then (try ((1.0 - (.remaining_fraction | tonumber)) * 100.0 | clamp(0; 100)) catch 0)
                else 0 end),
          reset: ((if ((try (.reset_in_seconds | tonumber) catch 0) != 0) then ($now + (.reset_in_seconds | tonumber) | floor)
                   elif (.reset_time | ps_bool) then (.reset_time | tostring | parse_iso)
                   else (try (.resets_at | tonumber | floor) catch 0) end)
                  | if . > 0 then tostring else "" end) }
      else {pct: "", reset: ""} end;
    def effort_str:
      if . == null then ""
      elif type == "string" then (capture("level=(?<l>[^;}]+)").l // .) | gsub("^\\s+|\\s+$"; "")
      elif type == "object" then (.level // .Level // .effort // .effortLevel // "") | tostring
      else "" end;
    def num_or_empty: if . == null then "" elif type == "number" then tostring elif type == "string" then ((tonumber? // "") | tostring) else "" end;
    def pct_of: if type == "number" then . elif type == "object" then (.used_percentage // 0) else null end;
    (if type == "object" then . else {} end)
    | (.quota | if type == "object" then . else {} end) as $q
    | (.rate_limits | if type == "object" then . else {} end) as $rl
    | (pick_5h($q; $rl) | bucket($now)) as $b5
    | (pick_7d($q; $rl) | bucket($now)) as $b7
    | [
      (([.model | if type == "string" then . elif type == "object" then (.display_name, .id) else empty end
         | select(type == "string" and . != "")] | first) // "agy"),
      ( (if .effort then (.effort|effort_str)
         elif (.model|type) == "object" and .model.effort then (.model.effort|effort_str)
         elif (.model|type) == "object" and .model.effort_level then (.model.effort_level|effort_str)
         else "" end) ),
      (if (.model|type) == "object" then (.model.param_summary // "") else "" end),
      (.workspace.current_dir // .cwd // ""),
      (.session_name // ""),
      (.cost.total_cost_usd | num_or_empty),
      (.cost.total_lines_added | num_or_empty),
      (.cost.total_lines_removed | num_or_empty),
      (if .context_window then (.context_window | if type == "object" then (.used_percentage // 0) else . end | num_or_empty) else "" end),
      (if (.context_window|type) == "object" then (.context_window.total_input_tokens | num_or_empty) else "" end),
      (if (.context_window|type) == "object" then (.context_window.context_window_size // 1048576 | num_or_empty) else "" end),
      ($b5.pct | num_or_empty),
      $b5.reset,
      ($b7.pct | num_or_empty),
      $b7.reset,
      (.version // "" | tostring),
      (.cost.total_duration_ms | num_or_empty),
      (if (.model|type) == "object" and (.model.max_mode | ps_bool) then "1" else "" end),
      (.transcript_path // "")
    ] | map(tostring | gsub("[\u001f\r\n]+"; " ")) | join("\u001f")
  ' 2>/dev/null
) || exit 0
[ -z "$MODEL" ] && exit 0

# No duration in the payload: use the age of the transcript file (birth time)
if [ -z "$DURATION_MS" ] && [ -n "$TRANSCRIPT" ] && [ -e "$TRANSCRIPT" ]; then
  birth=$(stat -c %W "$TRANSCRIPT" 2>/dev/null || stat -f %B "$TRANSCRIPT" 2>/dev/null)
  case $birth in
    ''|*[!0-9]*|0) ;;
    *) age=$(( $(date +%s) - birth )); [ "$age" -gt 0 ] && DURATION_MS=$(( age * 1000 )) ;;
  esac
fi

# --- Vivid High-Contrast Palette (matte black friendly, no pastels) ---
ESC=$'\033'
RESET="${ESC}[0m"; BOLD="${ESC}[1m"
C_AGY="${ESC}[38;2;0;229;255m"    # Vivid cyan (primary, ctx bar)
C_FROST="${ESC}[38;2;58;141;255m"    # Vivid blue (5h bar)
C_SLATE="${ESC}[38;2;255;140;0m"     # Vivid orange (folder, git, 7d bar)
C_MUTED="${ESC}[38;2;150;150;150m"   # Neutral gray (labels, separators)
C_DARK="${ESC}[38;2;55;55;55m"       # Empty bar segments
C_WHITE="${ESC}[38;2;255;255;255m"   # Pure white
C_WARN="${ESC}[38;2;255;214;10m"     # Vivid yellow (cost, >=65%)
C_ALERT="${ESC}[38;2;255;59;78m"     # Vivid red (>=85%)
C_GREEN="${ESC}[38;2;43;224;74m"     # Vivid green (+lines)
C_RED="${ESC}[38;2;255;59;78m"       # Vivid red (-lines)
C_SESSION="${ESC}[38;2;0;229;255m"   # Session name color (change RGB here)

G_AGY="▸"; G_SEP="│"; G_BAR="━"; G_GIT="⎇"
SEP=" ${C_MUTED}${G_SEP}${RESET} "

# Round to 1 decimal, drop trailing .0
round1() { awk -v n="$1" 'BEGIN { s = sprintf("%.1f", n); sub(/\.0$/, "", s); print s }'; }

format_number() {
  awk -v n="${1:-0}" 'BEGIN {
    if (n <= 0) { print "0"; exit }
    if (n >= 1000000) { s = sprintf("%.1f", n/1000000); sub(/\.0$/, "", s); print s "M" }
    else if (n >= 1000) { s = sprintf("%.1f", n/1000); sub(/\.0$/, "", s); print s "k" }
    else print n
  }'
}

# Echo color for a percentage: alert >=85, warn >=65, else given color
level_color() {
  local lvl
  lvl=$(awk -v p="$1" 'BEGIN { print (p >= 85) ? 2 : (p >= 65) ? 1 : 0 }')
  case $lvl in 2) printf '%s' "$C_ALERT" ;; 1) printf '%s' "$C_WARN" ;; *) printf '%s' "$2" ;; esac
}

get_bar() { # pct width activeColor
  local filled empty col f="" e="" i
  filled=$(awk -v p="$1" -v w="$2" 'BEGIN { if (p < 0) p = 0; if (p > 100) p = 100; printf "%d", (p/100*w) + 0.5 }')
  [ "$filled" -gt "$2" ] && filled=$2
  empty=$(( $2 - filled ))
  col=$(level_color "$1" "$3")
  for ((i = 0; i < filled; i++)); do f+="$G_BAR"; done
  for ((i = 0; i < empty; i++)); do e+="$G_BAR"; done
  printf '%s' "${col}${f}${C_DARK}${e}${RESET}"
}

# Format a unix timestamp: GNU date (-d @ts) first, then BSD/macOS date (-r ts)
fmt_epoch() { date -d "@$1" "+$2" 2>/dev/null || date -r "$1" "+$2" 2>/dev/null; }

reset_strs() { # unixSeconds is7Day -> "abs · rel"
  local target=$1 now diff abs rel d h m
  now=$(date +%s)
  diff=$(( target - now ))
  if [ "$2" = 1 ]; then abs=$(fmt_epoch "$target" '%a %H:%M'); else abs=$(fmt_epoch "$target" '%H:%M'); fi
  if [ "$diff" -le 0 ]; then rel="now"
  elif [ "$diff" -lt 60 ]; then rel="in <1m"
  else
    d=$(( diff / 86400 )); h=$(( diff % 86400 / 3600 )); m=$(( diff % 3600 / 60 ))
    if [ "$d" -gt 0 ]; then rel="in ${d}d"; [ "$h" -gt 0 ] && rel+=" ${h}h"
    elif [ "$h" -gt 0 ]; then rel="in ${h}h"; [ "$m" -gt 0 ] && rel+=" ${m}m"
    else rel="in ${m}m"; fi
  fi
  printf '%s' "${abs} ${G_SEP} ${rel}"
}

# 1. Model & effort
summary=()
[ -n "$PARAM" ] && summary+=("$PARAM")
if [ -n "$EFFORT" ]; then
  cap_effort=$(printf '%s' "$EFFORT" | awk '{ print toupper(substr($0,1,1)) tolower(substr($0,2)) }')
  shopt -s nocasematch
  [[ "$PARAM" == *"$cap_effort"* ]] || summary+=("$cap_effort")
  shopt -u nocasematch
fi
model_summary=""
if [ ${#summary[@]} -gt 0 ]; then
  joined=$(printf "%s ${G_SEP} " "${summary[@]}"); joined=${joined% "${G_SEP}" }
  model_summary=" ${C_MUTED}(${joined})${RESET}"
fi
model_part="${C_AGY}${G_AGY} ${C_WHITE}${BOLD}${MODEL}${RESET}${model_summary}"
[ -n "$MAX_MODE" ] && model_part+=" ${C_ALERT}[MAX]${RESET}"

# 2. Workspace directory
dir_display="workspace"
if [ -n "$WORKDIR" ]; then
  if [ "$WORKDIR" = "$HOME" ]; then dir_display="~"
  elif [[ "$WORKDIR" == "$HOME/"* ]]; then dir_display="~${WORKDIR#"$HOME"}"
  else
    win=$WORKDIR
    case $win in [A-Za-z]:\\*) win=${win//\\//} ;; esac
    dir_display=$(basename "$win"); fi
fi
dir_part="${C_SLATE}${dir_display}${RESET}"

# 3. Git status (cached for a few seconds per directory; git is the slowest part)
GIT_CACHE_TTL=${AGY_STATUSLINE_GIT_TTL:-3}

# Prints fields separated by \x1f: inrepo branch hash dirty(0/1) ahead behind
git_info() {
  local dir=$1 branch hash dirty=0 ahead="" behind="" counts
  if [ "$(git -C "$dir" rev-parse --is-inside-work-tree 2>/dev/null)" != "true" ]; then
    printf '0\x1f\x1f\x1f0\x1f\x1f\n'; return
  fi
  branch=$(git -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)
  [ -z "$branch" ] && branch="detached"
  hash=$(git -C "$dir" rev-parse --short HEAD 2>/dev/null)
  [ -n "$(git -C "$dir" status --porcelain 2>/dev/null)" ] && dirty=1
  # "behind ahead" relative to the upstream branch, if one is set
  if counts=$(git -C "$dir" rev-list --left-right --count '@{upstream}...HEAD' 2>/dev/null); then
    behind=${counts%%[[:space:]]*}; ahead=${counts##*[[:space:]]}
  fi
  printf '1\x1f%s\x1f%s\x1f%s\x1f%s\x1f%s\n' "$branch" "$hash" "$dirty" "$ahead" "$behind"
}

git_info_cached() {
  local dir=$1 cache_dir key cache now ts="" data="" age tmp
  # No caching when disabled
  case $GIT_CACHE_TTL in ''|*[!0-9]*|0) git_info "$dir"; return ;; esac
  # Per-user cache in the home directory (never a shared /tmp path)
  cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/antigravity-statusline"
  mkdir -p -m 700 "$cache_dir" 2>/dev/null
  # Only trust a real directory that we own; otherwise skip the cache entirely
  if [ ! -d "$cache_dir" ] || [ -L "$cache_dir" ] || [ ! -O "$cache_dir" ]; then
    git_info "$dir"; return
  fi
  chmod 700 "$cache_dir" 2>/dev/null
  key="$(printf '%s' "$dir" | cksum | cut -d' ' -f1)-${#dir}"
  cache="$cache_dir/git-$key"
  now=$(date +%s)
  if [ -f "$cache" ] && [ ! -L "$cache" ] && [ -O "$cache" ]; then
    { IFS= read -r ts; IFS= read -r data; } < "$cache" 2>/dev/null
    # Timestamp must be plain digits before it is used in arithmetic
    case $ts in ''|*[!0-9]*) ts=0 ;; esac
    age=$(( now - 10#$ts ))
    if [ "$age" -ge 0 ] && [ "$age" -lt "$GIT_CACHE_TTL" ]; then
      printf '%s\n' "$data"; return
    fi
  fi
  data=$(git_info "$dir")
  if tmp=$(mktemp "$cache_dir/.tmp.XXXXXX" 2>/dev/null); then
    printf '%s\n%s\n' "$now" "$data" > "$tmp" && mv -f "$tmp" "$cache" 2>/dev/null || rm -f "$tmp"
  fi
  printf '%s\n' "$data"
}

git_part=""
if [ -n "$WORKDIR" ] && [ -d "$WORKDIR" ]; then
  IFS=$'\x1f' read -r g_in branch hash g_dirty ahead behind <<< "$(git_info_cached "$WORKDIR")"
  if [ "$g_in" = 1 ]; then
    dirty=""; [ "$g_dirty" = 1 ] && dirty="${C_WARN}*${RESET}"
    git_part="${C_SLATE}${G_GIT} ${branch}${dirty}${RESET}"
    sync=""
    [ -n "$ahead" ] && [ "$ahead" -gt 0 ] 2>/dev/null && sync+=" ${C_GREEN}↑${ahead}${RESET}"
    [ -n "$behind" ] && [ "$behind" -gt 0 ] 2>/dev/null && sync+=" ${C_ALERT}↓${behind}${RESET}"
    git_part+="${sync}"
    [ -n "$hash" ] && git_part+=" ${C_MUTED}(${hash})${RESET}"
  fi
fi
[ -z "$git_part" ] && git_part="${C_MUTED}(local)${RESET}"

line1="${model_part}${SEP}${dir_part}${SEP}${git_part}"

# 4. Session name
[ -n "$SESSION" ] && line1+="${SEP}${C_SESSION}[${SESSION}]${RESET}"

# 5. Cost
if [ -n "$COST" ] && awk -v c="$COST" 'BEGIN { exit !(c > 0) }'; then
  cost_fmt=$(awk -v c="$COST" 'BEGIN { s = sprintf("%.3f", c); sub(/0+$/, "", s); sub(/\.$/, "", s); print s }')
  line1+="${SEP}${C_WARN}\$${cost_fmt}${RESET}"
fi

# 5b. Session time & burn rate ($/h shown once the session is at least 5 minutes old)
if [ -n "$DURATION_MS" ] && [ "${DURATION_MS%.*}" -gt 0 ] 2>/dev/null; then
  dur_fmt=$(awk -v ms="$DURATION_MS" 'BEGIN {
    m = int(ms / 60000); h = int(m / 60); m = m % 60
    if (h > 0) printf "%dh %dm", h, m; else if (m > 0) printf "%dm", m; else print "<1m"
  }')
  time_part="${C_MUTED}⏱ ${C_WHITE}${dur_fmt}${RESET}"
  if [ -n "$COST" ]; then
    rate=$(awk -v c="$COST" -v ms="$DURATION_MS" 'BEGIN {
      if (ms < 300000 || c <= 0) exit
      printf "%.2f", c / (ms / 3600000)
    }')
    [ -n "$rate" ] && time_part+=" ${C_MUTED}·${RESET} ${C_WARN}\$${rate}/h${RESET}"
  fi
  line1+="${SEP}${time_part}"
fi

# 6. Diffs
add=${ADDED:-0}; rem=${REMOVED:-0}
if [ "${add%.*}" -gt 0 ] 2>/dev/null || [ "${rem%.*}" -gt 0 ] 2>/dev/null; then
  line1+="${SEP}${C_GREEN}+${add}${RESET}${C_MUTED}/${RESET}${C_RED}-${rem}${RESET}"
fi

# --- Line 2: context window & rate limits ---
line2=""
append2() { if [ -z "$line2" ]; then line2="$1"; else line2+="${SEP}$1"; fi; }

if [ -n "$CTX_PCT" ]; then
  bar=$(get_bar "$CTX_PCT" 10 "$C_AGY")
  cval=$(level_color "$CTX_PCT" "$C_AGY")
  tok=""
  if [ -n "$IN_TOK" ] && [ -n "$MAX_TOK" ]; then
    tok=" ${C_MUTED}(In: ${C_AGY}$(format_number "$IN_TOK")${C_MUTED} / $(format_number "$MAX_TOK"))${RESET}"
  fi
  append2 "${C_MUTED}ctx:${RESET} ${bar} ${cval}$(round1 "$CTX_PCT")%${RESET}${tok}"
fi

if [ -n "$H5_PCT" ]; then
  bar=$(get_bar "$H5_PCT" 8 "$C_FROST")
  cval=$(level_color "$H5_PCT" "$C_FROST")
  rs=""; [ -n "$H5_RESET" ] && rs=" ${C_MUTED}($(reset_strs "${H5_RESET%.*}" 0))${RESET}"
  append2 "${C_MUTED}5h:${RESET} ${bar} ${cval}$(round1 "$H5_PCT")%${RESET}${rs}"
fi

if [ -n "$D7_PCT" ]; then
  bar=$(get_bar "$D7_PCT" 8 "$C_SLATE")
  cval=$(level_color "$D7_PCT" "$C_SLATE")
  rs=""; [ -n "$D7_RESET" ] && rs=" ${C_MUTED}($(reset_strs "${D7_RESET%.*}" 1))${RESET}"
  warn7=""
  awk -v p="$D7_PCT" 'BEGIN { exit !(p >= 85) }' && warn7="${C_ALERT}${BOLD}⚠${RESET} "
  append2 "${warn7}${C_MUTED}7d:${RESET} ${bar} ${cval}$(round1 "$D7_PCT")%${RESET}${rs}"
fi

# Version badge (end of line 2)
badge="agy"
[ -n "$VERSION" ] && badge="agy v${VERSION}"
append2 "${C_AGY}${badge}${RESET}"

if [ -n "$line2" ]; then printf '%s\n%s\n' "$line1" "$line2"; else printf '%s\n' "$line1"; fi
