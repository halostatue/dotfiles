unset CARGO_HOME
unset ERL_AFLAGS
unset GOBIN
unset GOROOT
export MANPATH='/usr/share/man:/usr/local/share/man:/Applications/Ghostty.app/Contents/Resources/ghostty/../man:'
unset MIX_ARCHIVES
unset MIX_HOME
unset RIPGREP_CONFIG_PATH
unset RUSTUP_HOME
unset RUSTUP_TOOLCHAIN
export PATH='/Users/austin/.bun/bin:/Users/austin/.local/bin:/Users/austin/go/bin:/Users/austin/.deno/bin:/Applications/Ghostty.app/Contents/MacOS:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/pkg/env/global/bin:/System/Cryptexes/App/usr/bin:/Library/Apple/usr/bin:/Users/austin/.mix:/Users/austin/.mix/escripts:/opt/local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/opt/local/sbin:/opt/homebrew/sbin:/usr/sbin:/sbin'
if typeset -f __mise_pending_completions >/dev/null; then precmd_functions=("${(@)precmd_functions:#__mise_pending_completions}"); unfunction __mise_pending_completions; fi
if typeset -f __mise_clear_completions >/dev/null; then __mise_clear_completions; unset -f __mise_clear_completions; fi
autoload -Uz add-zsh-hook
add-zsh-hook -d precmd _mise_hook_precmd 2>/dev/null
add-zsh-hook -d chpwd _mise_hook_chpwd 2>/dev/null
(( $+functions[_mise_hook_precmd] )) && unset -f _mise_hook_precmd
(( $+functions[_mise_hook_chpwd] )) && unset -f _mise_hook_chpwd
(( $+functions[_mise_hook] )) && unset -f _mise_hook
(( $+functions[_mise_hook_env_state] )) && unset -f _mise_hook_env_state
(( $+functions[mise] )) && unset -f mise
unset MISE_SHELL
unset __MISE_DIFF
unset __MISE_SESSION
unset __MISE_ZSH_PRECMD_RUN
unset __MISE_ZSH_CHPWD_RAN
unset __MISE_ZSH_ACTIVATE_PATH
unset __MISE_ZSH_ACTIVATE_ENV
export PATH='/Users/austin/.local/share/mise/shims:/Users/austin/.bun/bin:/Users/austin/.local/bin:/Users/austin/go/bin:/Users/austin/.deno/bin:/Applications/Ghostty.app/Contents/MacOS:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/local/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/bin:/var/run/com.apple.security.cryptexd/codex.system/bootstrap/usr/appleinternal/bin:/pkg/env/global/bin:/System/Cryptexes/App/usr/bin:/Library/Apple/usr/bin:/Users/austin/.mix:/Users/austin/.mix/escripts:/opt/local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/opt/local/sbin:/opt/homebrew/sbin:/usr/sbin:/sbin'
export MISE_SHELL=zsh
if [ -z "${__MISE_ORIG_PATH:-}" ]; then
  export __MISE_ORIG_PATH="$PATH"
fi
export __MISE_ZSH_PRECMD_RUN=0
export __MISE_ZSH_CHPWD_RAN=0

mise() {
  local command
  command="${1:-}"
  if [ "$#" = 0 ]; then
    command /opt/local/bin/mise
    return
  fi
  shift

  case "$command" in
  deactivate|shell|sh)
    # if argv doesn't contains -h,--help
    if [[ ! " $@ " =~ " --help " ]] && [[ ! " $@ " =~ " -h " ]]; then
      eval "$(command /opt/local/bin/mise "$command" "$@")"
      return $?
    fi
    ;;
  esac
  command /opt/local/bin/mise "$command" "$@"
}
if [ -z "${_mise_cmd_not_found:-}" ]; then
    _mise_cmd_not_found=1
    [ -n "$(declare -f command_not_found_handler)" ] && eval "${$(declare -f command_not_found_handler)/command_not_found_handler/_command_not_found_handler}"

    function command_not_found_handler() {
        if [[ "$1" != "mise" && "$1" != "mise-"* ]] && /opt/local/bin/mise hook-not-found -s zsh -- "$1"; then
          # Refresh inline rather than through `_mise_hook`: `--no-hook-env` omits
          # that definition while still emitting this handler, and without a refresh
          # "$@" runs before the tool just installed is on PATH. Called with no
          # arguments `_mise_hook` is this same eval, so one inline call -- fish's
          # shape -- covers both modes and leaves nothing to keep in sync.
          #
          # MISE_SHELL is the gate `deactivate` turns off: it unsets the variable but
          # leaves this handler registered, and a shell the user deactivated must not
          # have mise's environment applied back to it.
          #
          # `--force` because an install just happened: with `hook_env.cache_ttl` set
          # and an inherited `__MISE_SESSION`, the TTL fast path returns before the
          # check that would notice it, and "$@" would fail exactly as before.
          if [ -n "${MISE_SHELL:-}" ]; then
            eval "$(/opt/local/bin/mise hook-env --shell-pid $$ --force -s zsh)"
          fi
          "$@"
        elif [ -n "$(declare -f _command_not_found_handler)" ]; then
            _command_not_found_handler "$@"
        else
            echo "zsh: command not found: $1" >&2
            return 127
        fi
    }
fi
