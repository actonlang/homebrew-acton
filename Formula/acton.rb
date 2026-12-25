class Acton < Formula
  desc "Delightful distributed programming language"
  homepage "https://acton.now/"
  license "BSD-3-Clause"

  head do
    url "https://github.com/actonlang/acton.git", branch: "main"

    depends_on "ghc@9.8" => :build
    depends_on "haskell-stack" => :build
  end

  # Stable installs use the release tarballs produced by actonlang/acton CI, to
  # avoid rebuilding the Acton compiler itself (Haskell dep). The
  # update-homebrew job sets the placeholder values before pushing to
  # actonlang/homebrew-acton repo
  on_macos do
    on_arm do
      url "https://github.com/actonlang/acton/releases/download/v0.33.0/acton-macos-aarch64-0.33.0.tar.xz"
      sha256 "329b81d36e74158132061276ca3c2f994ea18c25ffaadd902144cb5c17ebff03"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/v0.33.0/acton-macos-x86_64-0.33.0.tar.xz"
      sha256 "06dc1e0d765b0840e3644151c3e8edd91dd81a8019b62e8b63d1eadd83502c3e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/actonlang/acton/releases/download/v0.33.0/acton-linux-aarch64-0.33.0.tar.xz"
      sha256 "fea02c6a02f5ca5d15a8a19c7c915b4289777555762b4f55daad6c59c75c5322"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/v0.33.0/acton-linux-x86_64-0.33.0.tar.xz"
      sha256 "c48910de339ba5d63242813d164df42a88b062afa1df184d898a7ba2ea975bf2"
    end
  end

  def install
    if build.head?
      # Fix up stack config to not install project local GHC and use system GHC
      # which is idiomatic for Homebrew. Disable GHC version check as we want to
      # allow for minor version mismatches.
      inreplace "compiler/stack.yaml", "# system-ghc: true", <<~EOS
        system-ghc: true
        install-ghc: false
        allow-newer: true
        skip-ghc-check: true
      EOS

      ENV["BUILD_RELEASE"] = "1"
      system "make"
      # make puts the same layout in dist/ as the release tarball has at its root
      cd "dist"
    end

    bin.install "bin/acton"
    bin.install_symlink "acton" => "actonc"
    bin.install "bin/actondb"
    bin.install "bin/runacton"
    bin.install "bin/lsp-server-acton"
    prefix.install Dir["*"] - ["bin"]
    [:bash, :zsh, :fish].each do |shell|
      generate_completions_from_executable(bin/"acton", "--#{shell}-completion-script", opt_bin/"acton",
                                           shells: [shell], shell_parameter_format: :none)
    end
  end

  test do
    testapp = (testpath/"hello.act")
    testapp.write <<~EOS
      #!/usr/bin/env runacton
      actor main(env):
          action def __startup__():
              print("Hello World!")
              env.exit(0)
    EOS
    testapp.chmod 0755
    assert_equal "Hello World!\n", shell_output(testapp)
  end
end
