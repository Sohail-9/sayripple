# SPDX-License-Identifier: MIT
# Homebrew cask template, filled at release: the Release workflow sets `version`
# and `sha256` (the SHA-256 of SayRipple-macOS.dmg as listed in SHA256SUMS) and
# attaches the filled sayripple.rb to the release. The zero placeholder below
# never matches a real download, so an unfilled cask fails closed.
cask "sayripple" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/Sohail-9/sayripple/releases/download/v#{version}/SayRipple-macOS.dmg",
      verified: "github.com/Sohail-9/sayripple/"
  name "SayRipple"
  desc "Open-source voice and screen agent that clicks and types in your apps"
  homepage "https://github.com/Sohail-9/sayripple"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: ">= :sonoma"

  app "SayRipple.app"

  zap trash: [
    "~/.config/sayripple",
    "~/.sayripple",
    "~/Library/Application Support/SayRipple",
    "~/Library/Logs/SayRipple",
    "~/Library/Preferences/ai.sayripple.app.plist",
  ]

  caveats <<~EOS
    SayRipple is not notarized yet. The first time you open it, macOS blocks it:
    open System Settings > Privacy & Security and click Open Anyway.
  EOS
end
