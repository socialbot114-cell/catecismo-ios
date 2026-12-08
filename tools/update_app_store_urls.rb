require "json"
require "spaceship"

bundle_id = "br.com.CATECISMO.DAIGREJACAToLICA"
app_version = ENV.fetch("VERSION")
api_key = JSON.parse(File.read(ARGV.fetch(0)))

Spaceship::ConnectAPI.token = Spaceship::ConnectAPI::Token.from(hash: api_key)
app = Spaceship::ConnectAPI::App.find(bundle_id)
abort "App Store Connect app not found: #{bundle_id}" unless app

platform = Spaceship::ConnectAPI::Platform.map("ios")
app.ensure_version!(app_version, platform: platform)
app_info = app.fetch_edit_app_info
abort "Editable App Store information not found for version #{app_version}" unless app_info
version = app.get_edit_app_store_version(platform: platform)
abort "Editable iOS App Store version #{app_version} not found" unless version && version.version_string == app_version

# One folder per listing language under store-kit/metadata.
Dir.glob("store-kit/metadata/*/").sort.each do |metadata|
  locale = File.basename(metadata)
  privacy_url = File.read("#{metadata}privacy_url.txt").strip
  support_url = File.read("#{metadata}support_url.txt").strip

  info_localization = app_info.get_app_info_localizations.find { |item| item.locale == locale }
  info_localization ||= app_info.create_app_info_localization(attributes: { locale: locale })
  if info_localization.privacy_policy_url != privacy_url
    info_localization.update(attributes: { privacy_policy_url: privacy_url })
    puts "Updated privacy policy URL for #{locale}"
  end

  version_localization = version.get_app_store_version_localizations.find { |item| item.locale == locale }
  version_localization ||= version.create_app_store_version_localization(attributes: { locale: locale })
  if version_localization.support_url != support_url
    version_localization.update(attributes: { support_url: support_url })
    puts "Updated support URL for version #{app_version} (#{locale})"
  end
end
