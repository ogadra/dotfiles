mkdir -p $out
cp @feed@ $out/strata-feed.json
cp @signature@ $out/strata-feed.json.sig
cp @engine@ $out/strata-engine-@engineFolder@.tar.gz
