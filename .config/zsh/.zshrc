# Init-output cache: `_init_cache [dep...] -- cmd args...` sets REPLY to a cached copy of the command's output; callers
# `source $REPLY` at top level (not inside the helper) so the init scripts' typeset/local stay global. Key = resolved
# binary path (carries the version) + args. Regenerated when $ZDOTDIR/.zshrc or a dep file is newer, or after 24h.
# Force refresh: rm -rf ~/.cache/zsh-init
_init_cache() {
  local sep=$@[(i)--]
  local -a old deps=($ZDOTDIR/.zshrc ${@[1,sep-1]})
  shift sep
  local bin=${commands[$1]:A} out dep stale
  # never run a missing binary: mise's command_not_found hook could auto-install it and print its init script
  if [[ -z $bin ]]; then print -u2 "$1 not found, skipping init"; REPLY=/dev/null; return 1; fi
  local key=${bin}_${(j:_:)@[2,-1]}
  REPLY=${XDG_CACHE_HOME:-$HOME/.cache}/zsh-init/${key//[^[:alnum:]._-]/_}
  [[ -s $REPLY ]] || stale=1
  for dep in $deps; do [[ $dep -nt $REPLY ]] && stale=1; done
  old=($REPLY(N.mh+24)); (( $#old )) && stale=1
  (( stale )) || return 0
  out=$("$@") || { REPLY=/dev/null; return 1 }
  mkdir -p ${REPLY:h} && print -r -- $out >| $REPLY.$$ && mv -f $REPLY.$$ $REPLY
}

# mise first: its tools (sheldon, starship, atuin, zoxide, carapace) must be on PATH below
# not cached: its output embeds the caller's literal PATH, which a cache would freeze
eval "$(mise activate zsh)"

# vi mode must precede sheldon: zsh-abbr binds space with a bare `bindkey` (= current main keymap), so main must already be viins
bindkey -v
KEYTIMEOUT=1

bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^W' backward-kill-word
bindkey -M viins '^U' kill-whole-line

# cursor: beam in insert, block in normal; defined before starship init, which wraps zle-keymap-select
autoload -Uz add-zsh-hook
_cursor_beam() { print -n '\e[6 q' }
zle-keymap-select() { [[ $KEYMAP == vicmd ]] && print -n '\e[2 q' || _cursor_beam }
zle -N zle-keymap-select
zle -N zle-line-init _cursor_beam
add-zsh-hook preexec _cursor_beam

autoload -Uz select-quoted select-bracketed surround
zle -N select-quoted
zle -N select-bracketed
() {
  local m c
  for m in visual viopp; do
    for c in {a,i}{\',\",\`}; do bindkey -M $m $c select-quoted; done
    for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do bindkey -M $m $c select-bracketed; done
  done
}
zle -N delete-surround surround
zle -N add-surround surround
zle -N change-surround surround
bindkey -M vicmd cs change-surround
bindkey -M vicmd ds delete-surround
bindkey -M vicmd ys add-surround
bindkey -M visual S add-surround

# edit the buffer in $VISUAL and run it only if the editor exits 0 AND wrote the file (`:wq`/`:x` run; `:q!`/`:cq` cancel);
# the builtin edit-command-line ignores both, so cancelling would still run the line (gives up charwise `v` visual; `V` remains)
edit-and-run() {
  local f=$(mktemp) before rc
  print -rn -- $BUFFER >| $f
  before=$(stat -f %Fm $f)
  ${(Q)${(z)${VISUAL:-${EDITOR:-nvim}}}} $f </dev/tty
  rc=$?
  if (( rc == 0 )) && [[ $(stat -f %Fm $f) != $before ]]; then
    BUFFER=$(<$f)
    zle accept-line
  else
    zle reset-prompt
  fi
  rm -f $f
}
zle -N edit-and-run
bindkey -M vicmd v edit-and-run

# abbr (eager) before compinit; autosuggestions + fast-syntax-highlighting are zsh-defer'd
# sheldon: also invalidated by edits to its config or lock (`sheldon lock`)
_sheldon_cfg=${SHELDON_CONFIG_FILE:-${SHELDON_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/sheldon}/plugins.toml}
_init_cache $_sheldon_cfg ${SHELDON_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/sheldon}/${_sheldon_cfg:t:r}.lock -- sheldon source
unset _sheldon_cfg; source $REPLY

setopt NO_NOMATCH

autoload -Uz compinit && compinit
zstyle ':completion:*' menu select
export CARAPACE_BRIDGES='zsh,fish,bash,inshellisense'
_init_cache -- carapace _carapace zsh; source $REPLY

# --print-full-init: plain `init zsh` only prints a stub that spawns starship again
_init_cache -- starship init zsh --print-full-init; source $REPLY
_init_cache -- atuin init zsh; source $REPLY
bindkey -M vicmd '^R' atuin-search-vicmd
_init_cache -- zoxide init zsh; source $REPLY

export EDITOR=nvim
export VISUAL=nvim
export NVIM_APPNAME=nvim8
export BAT_THEME=TwoDark

alias gs="git status"
alias ga="git add"
alias gc="git commit"
alias gp="git push"
alias gpl="git pull"
alias gca="git commit --amend"
alias glp="git log --oneline --graph --decorate --all"
alias k="kubectl"
alias z1="zellij -l ~/.config/zellij/layouts/z1.kdl"
alias z2="zellij -l ~/.config/zellij/layouts/z2.kdl"

function nvims() {
  local items config
  items=("nvim-lazy2" "nvim-lazy" "chad-lazy" "default")
  config=$(printf "%s\n" "${items[@]}" | fzf --prompt=" Neovim Config  " --height=~50% --layout=reverse --border --exit-0)
  if [[ -z $config ]]; then
    echo "Nothing selected"
    return 0
  elif [[ $config == "default" ]]; then
    config=""
  fi
  NVIM_APPNAME=$config nvim "$@"
}

bindkey -s ^n "nvims\n"

# session scope: re-source safe, nothing persisted to zsh-abbr's user file; --force because nl/ls/tree shadow real commands
abbr --session --force --quieter nl=nvim
abbr --session --force --quieter ls='eza -al --icons --group-directories-first --git'
abbr --session --force --quieter ..='cd ..'
abbr --session --force --quieter ...='cd ../..'
abbr --session --force --quieter tree="eza -T -L 2 -I 'node_modules|*.pyc'"
abbr --session --force --quieter nvimtemp="nvim +'enew | file [Scratch] | setlocal buftype=nofile bufhidden=wipe noswapfile'"
abbr --session --force --quieter zshreload='exec zsh'

() {
  local f
  for f in ~/.zshrc ~/.zprofile; do
    if [[ -f $f && ! -L $f ]]; then
      print -u2 "warning: stray $f exists; follow the \"zsh\" section of ~/.dotfiles/README.md to move its lines into \$ZDOTDIR and delete it"
    fi
  done
}

# per-app macOS key repeat (ApplePressAndHoldEnabled=false); apps pick it up after restart
keyrepeat() {
  local action app id name choice
  local -a rows
  read "action?Key repeat: [e]nable / [d]isable? " || return
  case $action in
    e|enable)
      read -r "app?Program name: " || return
      [[ -n $app ]] || return 1
      id=$(osascript -e 'on run argv' -e 'id of app (item 1 of argv)' -e 'end run' $app) || return 1
      read -q "?Enable key repeat for $app ($id)? [y/N] " || { print; return 0 }
      print
      defaults write $id ApplePressAndHoldEnabled -bool false && print "Enabled. Restart $app."
      ;;
    d|disable)
      for id in ${(f)"$(defaults find ApplePressAndHoldEnabled | awk -F"'" '/^Found /{d=$2} /ApplePressAndHoldEnabled = 0;/{print d}')"}; do
        name=$(osascript -e 'on run argv' -e 'name of app id (item 1 of argv)' -e 'end run' $id 2>/dev/null) || name=$id
        rows+="$name"$'\t'"$id"
      done
      (( $#rows )) || { print "No program has key repeat enabled."; return 0 }
      choice=$(print -rl -- $rows | fzf --prompt="Disable key repeat> " --height=~50% --layout=reverse --border) || return 0
      id=${choice##*$'\t'}
      # delete rather than write true: restores the macOS default
      defaults delete $id ApplePressAndHoldEnabled && print "Disabled. Restart ${choice%%$'\t'*}."
      ;;
    *) print -u2 "keyrepeat: answer e or d"; return 1 ;;
  esac
}

ompb() {
  if [[ -z "$BW_SESSION" ]] || ! bw unlock --check &>/dev/null; then
    export BW_SESSION="$(bw unlock --raw)" || return 1
  fi
  omp "$@"
}
