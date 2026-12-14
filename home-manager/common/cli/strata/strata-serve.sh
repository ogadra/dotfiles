exec systemd-run --user --scope --quiet --unit=strata-serve \
  -p MemoryHigh=@0@ -p MemoryMax=@1@ @2@
