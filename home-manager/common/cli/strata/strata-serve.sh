exec systemd-run --user --scope --quiet --unit=strata-serve \
  -p MemoryHigh=@memoryHigh@ -p MemoryMax=@memoryMax@ @strataServeInner@
