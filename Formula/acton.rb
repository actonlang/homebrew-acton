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
      url "https://github.com/actonlang/acton/releases/download/tip/acton-macos-aarch64-0.32.0.20261205.14.29.tar.xz"
      sha256 "6988ca850fada47623ca00ac7ab4205e4dfb9dc67c0c7e7a95eca82ab971c0b2"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/tip/acton-macos-x86_64-0.32.0.20261205.14.29.tar.xz"
      sha256 "4e8f16fc84d63b6e39f021053b2494321eda7e5cd19f0d79acb20abdee3b301b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/actonlang/acton/releases/download/tip/acton-linux-aarch64-0.32.0.20261205.14.29.tar.xz"
      sha256 "5b2dcb249d7db98d68a1cf129024a0ebde4d3bbaf8624a564f92971481eb211e"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/tip/acton-linux-x86_64-0.32.0.20261205.14.29.tar.xz"
      sha256 "0f092239896b36382a4c9cd20a09bc9dd816202e7f17481c451ce1a3d23a4570"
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
          proc def __startup__():
              print("Hello World!")
              env.exit(0)
    EOS
    testapp.chmod 0755
    assert_equal "Hello World!\n", shell_output(testapp)
  end
end
