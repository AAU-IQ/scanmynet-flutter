#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint scanmynet_sdk.podspec` to validate before publishing.
#

# The shared measurement engine (scanmynet-core) is not kept in this repo. It is published as a
# GitHub release with two files: the compiled engine (an XCFramework) and the Swift interface
# generated from that same build. This podspec downloads both, once, the first time
# `pod install` reads it. CocoaPods does not run `prepare_command` for a plugin, which Flutter
# installs from a local path, so the download is done here.
#
# To move to another engine version, change these three values together (see CONTRIBUTING.md).
core_version = '0.3.1-beta.2'
core_zip_sha256 = 'dfeeb6d5d50a81851e116cf9b130204d6fda39753644e5c72463c04235fe8352'
core_swift_sha256 = 'bccf9aa25796657e2c54b79168501344b3df18d1a9ca96a6659d4265c389c1bd'

# These engine types have the names of this plugin's Pigeon messages. Both live in one Swift
# module, so the engine's get a Core prefix as its interface is saved.
core_renamed_types = %w[ScanConfig ScanError ScanProgress ScanResult ScanStep]

plugin_ios_dir = File.expand_path(File.dirname(__FILE__))
core_dir = File.join(plugin_ios_dir, 'ScanMyNetCore.xcframework')
core_swift = File.join(plugin_ios_dir, 'scanmynet_sdk', 'Sources', 'scanmynet_sdk', 'Core', 'ScanMyNetCore.swift')
core_stamp = File.join(core_dir, '.engine-version')
unless File.exist?(core_swift) && File.exist?(core_stamp) && File.read(core_stamp).strip == core_version
  require 'digest'
  require 'fileutils'
  require 'tmpdir'
  core_release = "https://github.com/AAU-IQ/scanmynet-artifacts/releases/download/v#{core_version}"
  core_fetch = lambda do |name, sha256, dir|
    path = File.join(dir, name)
    unless system('curl', '-fsSL', '--retry', '3', '-o', path, "#{core_release}/#{name}")
      raise "scanmynet_sdk: could not download #{core_release}/#{name}"
    end
    actual = Digest::SHA256.file(path).hexdigest
    unless actual == sha256
      raise "scanmynet_sdk: #{name} is not the expected file (sha256 #{actual}, expected #{sha256})"
    end
    path
  end
  Dir.mktmpdir do |tmp|
    zip = core_fetch.call("ScanMyNetCore-#{core_version}.xcframework.zip", core_zip_sha256, tmp)
    swift = core_fetch.call("ScanMyNetCore-#{core_version}.swift", core_swift_sha256, tmp)

    FileUtils.rm_rf(core_dir)
    unless system('unzip', '-q', '-o', zip, '-d', plugin_ios_dir)
      raise 'scanmynet_sdk: could not unpack the measurement engine'
    end

    # Internal access and an implementation-only import of the C module, so the engine's types
    # stay inside this plugin, then the Core prefix.
    source = File.read(swift, encoding: 'UTF-8')
    source = source.gsub(/^(\s*)import scanmynet_coreFFI/, '\\1@_implementationOnly import scanmynet_coreFFI')
    source = source.gsub(/\bpublic /, '').gsub(/\bopen (class|func|var)\b/, '\\1')
    core_renamed_types.each do |name|
      source = source.gsub(/(?<![A-Za-z0-9_])#{name}(?![A-Za-z0-9_])/, "Core#{name}")
    end
    FileUtils.mkdir_p(File.dirname(core_swift))
    File.write(core_swift, "// Downloaded from scanmynet-core #{core_version} by scanmynet_sdk.podspec. Do not edit.\n" + source)

    File.write(core_stamp, core_version)
  end
end

Pod::Spec.new do |s|
  s.name             = 'scanmynet_sdk'
  s.version          = '2.0.0'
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

  # The engine: a static library and its C header, downloaded above with its Swift interface
  # (Core/ScanMyNetCore.swift). No other pod is needed.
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
