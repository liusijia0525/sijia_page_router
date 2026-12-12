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

  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'FlutterMacOS'
  s.dependency 'sijia_base_kit'

  s.platform = :osx, '12.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '6.0'
end
