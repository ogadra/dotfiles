#!/usr/bin/env bash
set -euo pipefail

git ls-files -s -- "$@" | awk '
  $1 == "100755" { sub(/^[^\t]*\t/, ""); print; found = 1 }
  END {
    if (found) {
      print "drop the exec bit with chmod -x and run the script with bash" > "/dev/stderr"
      exit 1
    }
  }
'
