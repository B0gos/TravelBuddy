{
description = "Backend Server";
inputs = {
  nixpkgs.url = "https://channels.nixos.org/nixos-24.11/nixexprs.tar.xz";
  flake-utils.url = "github:numtide/flake-utils";
};
outputs = { self, nixpkgs, flake-utils }:
  flake-utils.lib.eachDefaultSystem (system:
    let
      pkgs = import nixpkgs {
        inherit system;
	config = {
	  allowUnfree = true;
	};
      };
    in
    {
      devShell =
        with pkgs; mkShell rec {
          buildInputs = [
            nodejs
	    mongodb
	];
        };
    });
}
