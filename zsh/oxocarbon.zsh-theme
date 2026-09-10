# oxocarbon1.zsh-theme
#
# A two-line prompt in the oxocarbon.nvim dark palette.
#
#   ╭─ ~/dev/oxocarbon.nvim   main  +1 ●2 ?1  ↑1
#   ╰─❯
#
# Line one is context: path, then git ref and working-tree state.
# Line two is where you type, so the cursor always lands in the same
# column no matter how long the path is. The right prompt carries the
# previous command's exit code and, for slow commands, its duration.
#
# Needs zsh 5.7+ and a truecolor terminal for %F{#rrggbb}; on a
# 256-color terminal zsh maps each color to the nearest available.
# Glyphs are Box Drawing / Arrows / Geometric Shapes -- no Nerd Font.

setopt prompt_subst
zmodload -F zsh/datetime +p:EPOCHREALTIME 2>/dev/null

# --- palette ---------------------------------------------------------
_OXO1_DIR='#3ddbd9'        # base08  cyan     path
_OXO1_BRANCH='#ee5396'     # base10  crimson  git branch
_OXO1_TAG='#be95ff'        # base14  purple   git tag
_OXO1_SHA='#82cfff'        # base15  pale     detached HEAD
_OXO1_STAGED='#42be65'     # base13  green    staged
_OXO1_UNSTAGED='#ff7eb6'   # base12  pink     modified
_OXO1_UNTRACKED='#78a9ff'  # base09  blue     untracked
_OXO1_CONFLICT='#ee5396'   # base10  crimson  conflicts
_OXO1_REMOTE='#33b1ff'     # base11  sky      ahead/behind
_OXO1_OK='#42be65'         # base13  green    prompt char, ok
_OXO1_ERR='#ee5396'        # base10  crimson  prompt char, failed
_OXO1_RULE='#525252'       # base03  grey     frame
_OXO1_MUTED='#525252'      # base03  grey     timing, host

if (( ! ${+functions[__git_prompt_git]} )); then
  function __git_prompt_git() { GIT_OPTIONAL_LOCKS=0 command git "$@" }
fi

# --- git -------------------------------------------------------------
# One `git status --porcelain=v2 --branch` yields the ref, the upstream
# divergence and every file state, so the whole segment costs a single
# git invocation.
function _oxo1_git_prompt_info() {
  local status_out
  status_out=$(__git_prompt_git status --porcelain=v2 --branch \
    --ignore-submodules="${GIT_STATUS_IGNORE_SUBMODULES:-dirty}" 2>/dev/null) || return 0
  [[ "$(__git_prompt_git config --get oh-my-zsh.hide-info 2>/dev/null)" == 1 ]] && return 0

  local line head oid ab xy
  integer staged=0 unstaged=0 untracked=0 conflicts=0 ahead=0 behind=0

  while IFS= read -r line; do
    case $line in
      '# branch.oid '*)  oid=${line#\# branch.oid } ;;
      '# branch.head '*) head=${line#\# branch.head } ;;
      '# branch.ab '*)
        ab=${line#\# branch.ab }
        ahead=${${ab%% *}#+}
        behind=${${ab##* }#-}
        ;;
      # tracked entries: XY is columns 3-4, '.' meaning unchanged
      ('1 '*|'2 '*)
        xy=${line[3,4]}
        [[ ${xy[1]} != '.' ]] && (( ++staged ))
        [[ ${xy[2]} != '.' ]] && (( ++unstaged ))
        ;;
      'u '*) (( ++conflicts )) ;;
      '? '*) (( ++untracked )) ;;
    esac
  done <<< "$status_out"

  # branch, else exact tag, else short sha
  local ref color
  if [[ -n $head && $head != '(detached)' ]]; then
    ref=$head color=$_OXO1_BRANCH
  elif ref=$(__git_prompt_git describe --tags --exact-match HEAD 2>/dev/null); then
    color=$_OXO1_TAG
  else
    ref=${oid[1,7]} color=$_OXO1_SHA
  fi
  [[ -n $ref ]] || return 0

  # a '%' in a ref name would be read as a prompt escape once this is
  # substituted back into $PROMPT, so double it
  local out=" %F{$color}${ref//\%/%%}%f"

  local flags=''
  (( conflicts )) && flags+=" %F{$_OXO1_CONFLICT}✖${conflicts}%f"
  (( staged ))    && flags+=" %F{$_OXO1_STAGED}+${staged}%f"
  (( unstaged ))  && flags+=" %F{$_OXO1_UNSTAGED}●${unstaged}%f"
  (( untracked )) && flags+=" %F{$_OXO1_UNTRACKED}?${untracked}%f"
  [[ -n $flags ]] && out+=" $flags[2,-1]"

  local track=''
  (( ahead ))  && track+="↑${ahead}"
  (( behind )) && track+="↓${behind}"
  [[ -n $track ]] && out+=" %F{$_OXO1_REMOTE}${track}%f"

  echo "$out"
}

if (( ${+functions[_omz_register_handler]} )); then
  function oxo1_git_prompt_info() {
    echo -n "${_OMZ_ASYNC_OUTPUT[_oxo1_git_prompt_info]}"
  }
  _omz_register_handler _oxo1_git_prompt_info
else
  function oxo1_git_prompt_info() { _oxo1_git_prompt_info }
fi

# --- command duration ------------------------------------------------
# Only shown past a threshold, so the prompt stays quiet for the
# hundreds of fast commands and calls out the one that took a minute.
: ${OXO1_SLOW_THRESHOLD:=2}

function _oxo1_preexec() { _OXO1_STARTED=$EPOCHREALTIME }

function _oxo1_precmd() {
  _OXO1_ELAPSED=''
  [[ -n $_OXO1_STARTED ]] || return
  integer secs=$(( EPOCHREALTIME - _OXO1_STARTED ))
  unset _OXO1_STARTED
  (( secs >= OXO1_SLOW_THRESHOLD )) || return
  local dur
  if (( secs >= 3600 )); then
    dur="$(( secs / 3600 ))h$(( (secs % 3600) / 60 ))m"
  elif (( secs >= 60 )); then
    dur="$(( secs / 60 ))m$(( secs % 60 ))s"
  else
    dur="${secs}s"
  fi
  # Pre-colored here rather than in $RPROMPT: a '}' from %F{#rrggbb}
  # would close a ${...:+...} in the prompt string, because parameter
  # expansion runs before prompt escapes are parsed.
  _OXO1_ELAPSED=" %F{$_OXO1_MUTED}${dur}%f"
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _oxo1_preexec
add-zsh-hook precmd _oxo1_precmd

# --- prompt ----------------------------------------------------------
# Show user@host only over SSH, where knowing the box actually matters.
if [[ -n $SSH_CONNECTION || -n $SSH_CLIENT ]]; then
  _OXO1_HOST="%F{$_OXO1_MUTED}%n@%m%f "
else
  _OXO1_HOST=''
fi

# %(5~|...) keeps long paths from wrapping: first component, ellipsis,
# last three -- and the plain path when it is already short enough.
_OXO1_PATH='%F{'$_OXO1_DIR'}%(5~|%-1~/…/%3~|%~)%f'

PROMPT="%F{$_OXO1_RULE}╭─%f ${_OXO1_HOST}${_OXO1_PATH}"'$(oxo1_git_prompt_info)'$'\n'
PROMPT+="%F{$_OXO1_RULE}╰─%f%B%(?.%F{$_OXO1_OK}.%F{$_OXO1_ERR})❯%f%b "

RPROMPT="%(?..%F{$_OXO1_ERR}✘ %?%f)"'$_OXO1_ELAPSED'

# Keep the right prompt on screen only for the line being edited.
setopt transient_rprompt
