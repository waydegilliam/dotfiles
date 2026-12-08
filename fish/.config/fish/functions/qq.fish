function qq --description "Quick question via codex (fast mode, low thinking)"
  if test (count $argv) -eq 0
    echo "usage: qq <question>" >&2
    return 1
  end
  set -l err (mktemp)
  function __qq_cleanup --on-signal INT --on-signal TERM --inherit-variable err
    rm -f -- "$err"
  end
  codex exec \
    --skip-git-repo-check \
    --ephemeral \
    --disable hooks \
    -s read-only \
    -m gpt-5.4-mini \
    -c 'service_tier="fast"' \
    -c 'model_reasoning_effort="none"' \
    -c 'tools.web_search=true' \
    "$argv" 2>$err | glow -
  set -l exit_code $pipestatus[1]
  if test $exit_code -ne 0
    cat -- "$err" >&2
  end
  rm -f -- "$err"
  functions -e __qq_cleanup
  return $exit_code
end
