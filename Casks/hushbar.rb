# The release workflow updates the version and the checksum.
cask "hushbar" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/StayPirate/hushbar/releases/download/v#{version}/Hushbar-#{version}.zip"
  name "Hushbar"
  desc "Menu bar app to mute and unmute the microphone"
  homepage "https://github.com/StayPirate/hushbar"

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "Hushbar.app"

  # Unlike `quit`, `signal` is skipped during upgrades. Quitting Hushbar reactivates the
  # microphone, which must not happen in the background while the user is muted.
  uninstall signal: ["TERM", "io.github.staypirate.hushbar"]

  zap trash: "~/Library/Preferences/io.github.staypirate.hushbar.plist"

  caveats <<~EOS
    Hushbar is not notarized by Apple, so macOS blocks it the first time you open it.
    To allow it: System Settings > Privacy & Security > Open Anyway.
  EOS
end
