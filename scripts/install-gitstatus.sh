install -Dm755 "$version/bin/gitstatusd" "$out/bin/gitstatusd"
install -Dm644 -t "$out/share/gitstatus" "$version"/share/gitstatus/gitstatus.*
