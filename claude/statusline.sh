#!/usr/bin/env bash
# Claude Code status line, oxocarbon palette (matches zsh/oxocarbon.zsh-theme).
#
#   ~/dotfiles  master  Fable 5.1  ctx 12%  5h ▓▓▓░░░░░░░ 23% (2h10m)  7d ▓▓▓▓░░░░░░ 41% (3d4h)
#
# Reads the session JSON that Claude Code pipes to stdin. Needs jq.

input=$(cat)

# --- palette ---------------------------------------------------------
c() { printf '\033[38;2;%d;%d;%dm' "$@"; }
DIR=$(c 61 219 217)      # base08 cyan
BRANCH=$(c 238 83 150)   # base10 crimson
MODEL=$(c 190 149 255)   # base14 purple
OK=$(c 66 190 101)       # base13 green
WARN=$(c 255 126 182)    # base12 pink
ERR=$(c 238 83 150)      # base10 crimson
MUTED=$(c 82 82 82)      # base03 grey
FG=$(c 221 225 230)      # base05 text
R=$'\033[0m'

# --- pull fields (one jq call) ---------------------------------------
IFS=$'\t' read -r cwd model ctx fh_pct fh_reset sd_pct sd_reset < <(
  jq -r '[
    .workspace.current_dir // .cwd // "",
    .model.display_name // "",
    (.context_window.used_percentage // "" | tostring),
    (.rate_limits.five_hour.used_percentage // "" | tostring),
    (.rate_limits.five_hour.resets_at // "" | tostring),
    (.rate_limits.seven_day.used_percentage // "" | tostring),
    (.rate_limits.seven_day.resets_at // "" | tostring)
  ] | @tsv' <<<"$input"
)

# --- directory + git -------------------------------------------------
dir=${cwd/#$HOME/\~}
branch=""
if [[ -n $cwd ]]; then
  branch=$(GIT_OPTIONAL_LOCKS=0 git -C "$cwd" symbolic-ref --short -q HEAD 2>/dev/null \
        || GIT_OPTIONAL_LOCKS=0 git -C "$cwd" rev-parse --short HEAD 2>/dev/null)
  if [[ -n $branch ]] && [[ -n $(GIT_OPTIONAL_LOCKS=0 git -C "$cwd" status --porcelain 2>/dev/null | head -1) ]]; then
    branch+="*"
  fi
fi

# --- helpers ---------------------------------------------------------
pct_color() {  # pick a color by percentage
  local p=${1%.*}
  if   (( p >= 90 )); then printf '%s' "$ERR"
  elif (( p >= 70 )); then printf '%s' "$WARN"
  else                     printf '%s' "$OK"; fi
}
bar() {  # 10-cell bar
  local p=${1%.*} n; n=$(( (p + 5) / 10 )); (( n > 10 )) && n=10
  printf '%s%s' "$(printf '▓%.0s' $(seq 1 $n))" "$(printf '░%.0s' $(seq 1 $((10 - n))))"
}
until_reset() {  # epoch -> "2h10m" / "3d4h"
  local s=$(( $1 - $(date +%s) )); (( s < 0 )) && s=0
  local d=$(( s / 86400 )) h=$(( s % 86400 / 3600 )) m=$(( s % 3600 / 60 ))
  if   (( d > 0 )); then printf '%dd%dh' "$d" "$h"
  elif (( h > 0 )); then printf '%dh%dm' "$h" "$m"
  else                   printf '%dm' "$m"; fi
}
usage_seg() {  # label pct reset
  local label=$1 p=$2 reset=$3
  [[ -z $p ]] && return
  local col; col=$(pct_color "$p")
  printf '%s%s %s%s %s%d%%%s' "$MUTED" "$label" "$col" "$(bar "$p")" "$FG" "${p%.*}" "$R"
  [[ -n $reset ]] && printf ' %s(%s)%s' "$MUTED" "$(until_reset "$reset")" "$R"
}

# --- assemble --------------------------------------------------------
sep="${MUTED}  ${R}"
out="${DIR}${dir}${R}"
[[ -n $branch ]] && out+="${sep}${BRANCH} ${branch}${R}"
[[ -n $model ]] && out+="${sep}${MODEL}${model}${R}"
[[ -n $ctx ]] && out+="${sep}${MUTED}ctx ${R}$(pct_color "$ctx")${ctx%.*}%${R}"
seg=$(usage_seg "5h" "$fh_pct" "$fh_reset"); [[ -n $seg ]] && out+="${sep}${seg}"
seg=$(usage_seg "7d" "$sd_pct" "$sd_reset"); [[ -n $seg ]] && out+="${sep}${seg}"

printf '%s\n' "$out"
