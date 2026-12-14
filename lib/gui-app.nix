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
      launchSystems = builtins.filter (system: described.${system}.kind == "launch") (
        builtins.attrNames described
      );
    in
    if builtins.length locks != distinct locks then
      throw "${rel} locks has a duplicate"
    else if builtins.length files != distinct files then
      throw "${rel} files has a duplicate"
    else if targets == { } then
      throw "${rel} needs a target"
    else if builtins.length launchSystems > 1 then
      throw "${rel} has more than one launch target"
    else if launchSystems != [ ] && builtins.head launchSystems != "x86_64-linux" then
      throw "${rel} launches on ${builtins.head launchSystems}"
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
          {
            kind = "launch";
            bin = nonEmpty where "bin" target.bin;
            args = stringList "${where} args" target.args;
            failPattern = optionalString where "failPattern" target.failPattern;
          }
      else
        throw "${where} needs args, failPattern, and package"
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
      let
        extra = unexpected [ "version" ];
      in
      if extra != [ ] then
        throw "${where} has unexpected ${builtins.head extra}"
      else if builtins.isString target.version && target.version != "" then
        { kind = "compare"; }
      else if builtins.isFunction target.version then
        { kind = "compare"; }
      else
        throw "${where} version must be a non-empty string or a function"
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
      (target.package { inherit pkgs inputs; }).version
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
