_claude_profile() {
  local cur prev commands
  COMPREPLY=()
  cur="${COMP_WORDS[COMP_CWORD]}"
  prev="${COMP_WORDS[COMP_CWORD-1]}"
  commands="add init use list status default remove help"

  case "$prev" in
    claude-profile)
      COMPREPLY=($(compgen -W "$commands" -- "$cur"))
      return 0
      ;;
    init|use|default|remove|rm)
      local profiles_dir="${CLAUDE_PROFILES_DIR:-$HOME/.claude-profiles}"
      local config_file="$profiles_dir/config.json"
      if [[ -f "$config_file" ]]; then
        local profiles
        profiles=$(_CP_CONFIG="$config_file" python3 -c "
import json, os
with open(os.environ['_CP_CONFIG']) as f:
    for p in json.load(f).get('profiles', []):
        print(p)
" 2>/dev/null)
        COMPREPLY=($(compgen -W "$profiles" -- "$cur"))
      fi
      return 0
      ;;
  esac

  COMPREPLY=($(compgen -W "$commands" -- "$cur"))
  return 0
}

complete -F _claude_profile claude-profile
