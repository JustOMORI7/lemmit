
{
  description = "Lemmy Flutter Development Environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";

      pkgs = import nixpkgs {
        inherit system;

        config = {
          allowUnfree = true;
          android_sdk.accept_license = true;
        };
      };

      androidSdk = pkgs.androidenv.androidPkgs.androidsdk;
      jdk = pkgs.jdk17;

    in {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          flutter
          jdk
          androidSdk
          android-tools
        ];

        ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
        ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";

        JAVA_HOME = "${jdk}";

        shellHook = ''
          echo "Flutter Android development environment"
          echo "Flutter: $(flutter --version | head -n 1)"
          echo "Java: $(java -version 2>&1 | head -n 1)"
          echo ""
          echo "ANDROID_HOME=$ANDROID_HOME"
        '';
      };
    };
}

