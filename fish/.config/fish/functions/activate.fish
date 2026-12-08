function activate --description "Activate local .venv or venv"
  for dir in .venv venv
    if test -f "$dir/bin/activate.fish"
      source "./$dir/bin/activate.fish"
      return
    end
  end

  echo "No .venv or venv directory found" >&2
  return 1
end
