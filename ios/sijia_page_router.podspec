#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run `pod lib lint sijia_page_router.podspec` to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'sijia_page_router'
  s.version          = '0.0.1'
  s.summary          = 'Page Router Plugin'
  s.description      = <<-DESC
Page Router Plugin
                       DESC
  s.homepage         = 'https://github.com/liusijia0525/sijia_page_router'
  s.license          = { :file => '../LICENSE' }
  s.author           = 'sijia'

  # This will ensure the source files in Classes/ are included in the native
  # builds of apps using this FFI plugin. Podspec does not support relative
  # paths, so Classes contains a forwarder C file that relatively imports
  # `../src/*` so that the C sources can be shared among all target platforms.
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.dependency 'sijia_base_kit'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '6.0'
end
