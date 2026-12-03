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
      url "https://github.com/actonlang/acton/releases/download/v0.32.0/acton-macos-aarch64-0.32.0.tar.xz"
      sha256 "11220bf6aaeb49fa4e9188bb8a820dae6762e3bf95e4e28bea59763db21dbf74"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/v0.32.0/acton-macos-x86_64-0.32.0.tar.xz"
      sha256 "5c59efcfb7fd0192fac5c76a6c90346bd380790fc015f07bfa39987af117d832"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/actonlang/acton/releases/download/v0.32.0/acton-linux-aarch64-0.32.0.tar.xz"
      sha256 "1e01636df175affc93cb59cae1ba4ddb732475a0c9029b47156b2ed4acd94b47"
    end
    on_intel do
      url "https://github.com/actonlang/acton/releases/download/v0.32.0/acton-linux-x86_64-0.32.0.tar.xz"
      sha256 "96440810bd7d0e1cadc07c7ee85c9c8bb9b8bb221919841de6d5d1e52e7141a9"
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
    # On macOS, brew test puts the SDK include directory in CPATH. clang, which
    # zig runs, then finds the SDK C headers before the libc++ headers, and
    # libc++, which zig builds for every program, does not compile.
    ENV.delete "CPATH"

    testapp = (testpath/"hello.act")
    testapp.write <<~EOS
      #!/usr/bin/env runacton
      actor main(env):
          print("Hello World!")
          env.exit(0)
    EOS
    testapp.chmod 0755
    assert_equal "Hello World!\n", shell_output(testapp)
  end
end
