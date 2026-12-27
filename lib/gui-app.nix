rec {
  describe =
    rel: file:
    let
      spec = import file;
      locks = stringList "${rel} locks" spec.locks;
      files = stringList "${rel} files" spec.files;
      targets =
        if builtins.isAttrs spec.targets then
          spec.targets
        else
          throw "${rel} targets must be an attribute set";
      described = builtins.mapAttrs (describeTarget rel) targets;
    in
    if builtins.length locks != distinct locks then
      throw "${rel} locks has a duplicate"
    else if builtins.length files != distinct files then
      throw "${rel} files has a duplicate"
    else if targets == { } then
      throw "${rel} needs a target"
    else
      {
        inherit locks files;
        targets = described;
      };

  describeTarget =
    rel: system: target:
    let
      where = "${rel} targets.${system}";
      names = if builtins.isAttrs target then builtins.attrNames target else [ ];
      unexpected = allowed: builtins.filter (name: builtins.elem name allowed == false) names;
    in
    if
      builtins.elem system [
        "x86_64-linux"
        "aarch64-darwin"
      ] == false
    then
      throw "${where} is on an unsupported system"
    else if builtins.isAttrs target == false then
      throw "${where} must be an attribute set"
    else if target ? bin then
      if target ? args && target ? failPattern && target ? package then
        let
          extra = unexpected [
            "bin"
            "args"
            "failPattern"
            "package"
          ];
        in
        if extra != [ ] then
          throw "${where} has unexpected ${builtins.head extra}"
        else if builtins.isFunction target.package == false then
          throw "${where} package must be a function"
        else
          launchRecord (nonEmpty where "bin" target.bin) (stringList "${where} args" target.args) (
            optionalString
              where
              "failPattern"
              target.failPattern
          ) null null null null
      else
        throw "${where} needs args, failPattern, and package"
    else if target ? app && target ? package then
      if target ? args && target ? failPattern then
        let
          extra = unexpected [
            "app"
            "args"
            "failPattern"
            "package"
          ];
        in
        if extra != [ ] then
          throw "${where} has unexpected ${builtins.head extra}"
        else if builtins.isFunction target.package == false then
          throw "${where} package must be a function"
        else
          launchRecord null (stringList "${where} args" target.args) (optionalString where "failPattern"
            target.failPattern
          ) (nonEmpty where "app" target.app) null null null
      else
        throw "${where} needs args, failPattern, and package"
    else if target ? format then
      if
        target ? version
        && target ? app
        && target ? args
        && target ? failPattern
        && target ? url
        && target ? sha256
      then
        let
          extra = unexpected [
            "version"
            "app"
            "args"
            "failPattern"
            "format"
            "url"
            "sha256"
          ];
        in
        if extra != [ ] then
          throw "${where} has unexpected ${builtins.head extra}"
        else if
          (builtins.isString target.version && target.version != "") || builtins.isFunction target.version
        then
          launchRecord null (stringList "${where} args" target.args)
            (optionalString where "failPattern" target.failPattern)
            (nonEmpty where "app" target.app)
            (archiveFormat where target.format)
            (httpsUrl where target.url)
            (hexSha256 where target.sha256)
        else
          throw "${where} version must be a non-empty string or a function"
      else
        throw "${where} needs version, app, args, failPattern, url, and sha256"
    else if target ? package then
      let
        extra = unexpected [ "package" ];
      in
      if extra != [ ] then
        throw "${where} has unexpected ${builtins.head extra}"
      else if builtins.isFunction target.package == false then
        throw "${where} package must be a function"
      else
        { kind = "compare"; }
    else if target ? version then
      throw "${where} needs app, format, url, and sha256"
    else
      throw "${where} needs bin, package, or version";

  versionOf =
    {
      spec,
      system,
      pkgs,
      inputs,
    }:
    let
      target = spec.targets.${system};
    in
    if target ? package then
      let
        pkg = target.package { inherit pkgs inputs; };
      in
      # pkgs.lib.getVersion imports inputs.nixpkgs, which this target may not lock
      pkg.version or (builtins.parseDrvName pkg.name).version
    else if builtins.isString target.version then
      target.version
    else if builtins.isFunction target.version then
      target.version { inherit pkgs inputs; }
    else
      throw "targets.${system} has no version";

  packageOf =
    {
      spec,
      system,
      pkgs,
      inputs,
    }:
    let
      target = spec.targets.${system};
    in
    if target ? package && builtins.isFunction target.package then
      target.package { inherit pkgs inputs; }
    else
      throw "targets.${system} has no package";

  launchRecord = bin: args: failPattern: app: format: url: sha256: {
    kind = "launch";
    inherit
      bin
      args
      failPattern
      app
      format
      url
      sha256
      ;
  };

  archiveFormat =
    where: value:
    if
      builtins.elem value [
        "zip"
        "dmg"
        "pkg"
      ]
    then
      value
    else
      throw "${where} format must be zip, dmg, or pkg";

  httpsUrl =
    where: value:
    if builtins.isString value && builtins.match "https://.+" value != null then
      value
    else
      throw "${where} url must be an https URL";

  hexSha256 =
    where: value:
    if builtins.isString value && builtins.match "[0-9a-f]{64}" value != null then
      value
    else
      throw "${where} sha256 must be 64 hex characters";

  distinct =
    items:
    builtins.length (
      builtins.attrNames (
        builtins.listToAttrs (
          map (name: {
            inherit name;
            value = null;
          }) items
        )
      )
    );

  stringList =
    where: value:
    if builtins.isList value && builtins.all (item: builtins.isString item && item != "") value then
      value
    else
      throw "${where} must be a list of non-empty strings";

  nonEmpty =
    where: name: value:
    if builtins.isString value && value != "" then
      value
    else
      throw "${where} ${name} must be a non-empty string";

  optionalString =
    where: name: value:
    if value == null then
      null
    else if builtins.isString value && value != "" then
      value
    else
      throw "${where} ${name} must be a non-empty string or null";
}
