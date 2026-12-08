function kpop --description "Kill process listening on port"
    set -l ports

    if test (count $argv) -gt 0
        set ports $argv
    else if not isatty stdin
        while read -l line
            set -a ports (string split ' ' -- (string trim -- "$line"))
        end
    end

    if test (count $ports) -eq 0
        echo "Usage: kpop <port>..." >&2
        return 1
    end

    for port in $ports
        if not string match -qr '^[0-9]+$' -- "$port"
            echo "kpop: invalid port '$port'" >&2
            return 1
        end
        set -l pids (lsof -t -nP -iTCP:$port -sTCP:LISTEN 2>/dev/null)
        if test (count $pids) -gt 0
            kill $pids
        end
    end
end
