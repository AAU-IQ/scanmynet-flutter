#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint scanmynet_sdk.podspec` to validate before publishing.
#

# The shared measurement engine (scanmynet-core) is not kept in this repo. It is published as a
# GitHub release, and this podspec downloads that release once, next to itself, the first time
# `pod install` reads it. CocoaPods does not run `prepare_command` for a plugin, which Flutter
# installs from a local path, so the download is done here.
#
# To move to another engine version, change these two values together, and regenerate
# Core/ScanMyNetCore.swift for that version (see CONTRIBUTING.md).
core_version = '0.3.1-beta.1'
core_sha256 = 'f05dcb1096a9605697aab7415d4807b64b5fa0ab38118e759c204f9e13bade00'

plugin_ios_dir = File.expand_path(File.dirname(__FILE__))
core_dir = File.join(plugin_ios_dir, 'ScanMyNetCore.xcframework')
core_stamp = File.join(core_dir, '.engine-version')
unless File.exist?(core_stamp) && File.read(core_stamp).strip == core_version
  require 'digest'
  require 'fileutils'
  require 'tmpdir'
  core_url = "https://github.com/AAU-IQ/scanmynet-artifacts/releases/download/v#{core_version}/ScanMyNetCore-#{core_version}.xcframework.zip"
  Dir.mktmpdir do |tmp|
    zip = File.join(tmp, 'ScanMyNetCore.xcframework.zip')
    unless system('curl', '-fsSL', '--retry', '3', '-o', zip, core_url)
      raise "scanmynet_sdk: could not download the measurement engine from #{core_url}"
    end
    actual = Digest::SHA256.file(zip).hexdigest
    unless actual == core_sha256
      raise "scanmynet_sdk: the downloaded engine is not the expected file (sha256 #{actual}, expected #{core_sha256})"
    end
    FileUtils.rm_rf(core_dir)
    unless system('unzip', '-q', '-o', zip, '-d', plugin_ios_dir)
      raise 'scanmynet_sdk: could not unpack the measurement engine'
    end
    File.write(core_stamp, core_version)
  end
end

Pod::Spec.new do |s|
  s.name             = 'scanmynet_sdk'
  s.version          = '1.5.0'
  s.summary          = 'Flutter plugin for the ScanMyNet network diagnostics SDK.'
  s.description      = <<-DESC
Runs a full home-network scan through the shared ScanMyNet measurement engine and
returns a structured diagnostics report to Flutter.
                       DESC
  s.homepage         = 'https://bitbucket.org/creativeadvtech/scanmynet_sdk'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'AAU' => 'info@aau.iq' }
  s.source           = { :path => '.' }
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # The Swift host code and the one Objective-C helper it needs (the default gateway comes
  # from the routing table, which Swift cannot read on iOS).
  s.source_files = 'scanmynet_sdk/Sources/scanmynet_sdk/**/*.swift',
                   'scanmynet_sdk/Sources/scanmynet_sdk_objc/**/*.{h,m}'
  s.public_header_files = 'scanmynet_sdk/Sources/scanmynet_sdk_objc/include/*.h'
  s.project_header_files = 'scanmynet_sdk/Sources/scanmynet_sdk_objc/route.h'

  # The engine: a static library and its C header, downloaded above. No other pod is needed.
  s.vendored_frameworks = 'ScanMyNetCore.xcframework'
  s.frameworks = 'CoreLocation', 'Network', 'NetworkExtension'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'

  # If your plugin requires a privacy manifest, for example if it uses any
  # required reason APIs, update the PrivacyInfo.xcprivacy file to describe your
  # plugin's privacy impact, and then uncomment this line. For more information,
  # see https://developer.apple.com/documentation/bundleresources/privacy_manifest_files
  # s.resource_bundles = {'scanmynet_sdk_privacy' => ['scanmynet_sdk/Sources/scanmynet_sdk/PrivacyInfo.xcprivacy']}
end
