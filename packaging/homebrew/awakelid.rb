# Homebrew cask template for your own tap (github.com/YOUR_GITHUB_USERNAME/homebrew-tap).
# After a release: set `version`, paste the SHA256 printed by scripts/build-app.sh, and push.
# Users then install with:  brew install --cask YOUR_GITHUB_USERNAME/tap/awakelid
cask "awakelid" do
  version "1.0.0"
  sha256 "REPLACE_WITH_SHA256_OF_AwakeLid-#{version}.zip"

  url "https://github.com/YOUR_GITHUB_USERNAME/AwakeLid/releases/download/v#{version}/AwakeLid-#{version}.zip"
  name "AwakeLid"
  desc "Keep your Mac awake with the lid closed, with one button"
  homepage "https://github.com/YOUR_GITHUB_USERNAME/AwakeLid"

  depends_on macos: ">= :ventura"

  app "AwakeLid.app"

  uninstall quit: "io.github.awakelid.AwakeLid"

  zap trash: "~/Library/Preferences/io.github.awakelid.AwakeLid.plist"

  caveats <<~EOS
    If you enabled "Don't Ask for Password", remove its rule after uninstalling:
      sudo rm -f /etc/sudoers.d/awakelid
  EOS
end
