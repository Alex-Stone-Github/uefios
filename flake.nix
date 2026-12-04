{
    description = "UEFI OS Shell";

    inputs = {
        nixpkgs.url = "github:Nixos/nixpkgs/nixpkgs-unstable";
    };

    outputs = { self, nixpkgs }:
    let
        system = "x86_64-linux";
        pkgs = nixpkgs.legacyPackages.${system};
    in {
        devShells.${system}.default = pkgs.mkShell {
            nativeBuildInputs = with pkgs; [
                gcc
                binutils
                qemu
                OVMF
                dosfstools
                mtools
                zig
                zls
                xorriso
            ];

            OVMFDIR = "${pkgs.OVMF.fd}/FV";

            shellHook = ''
            echo "Entering UEFI OS Shell"
            '';
        };
    };
}
