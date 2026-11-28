{
  system ? builtins.currentSystem,
}:
let
  outputs = import ./. { inherit system; };
in
builtins.attrValues (
  builtins.removeAttrs outputs.checks (
    map (name: "host-${name}") (builtins.attrNames outputs.waterSeven.hosts)
  )
)
