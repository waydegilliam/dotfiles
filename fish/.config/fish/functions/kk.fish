function kk --description "Kill current background processes"
  set -l pids (jobs -p)
  if test (count $pids) -eq 0
    echo "no background process"
    return 1
  end
  kill $pids
end
