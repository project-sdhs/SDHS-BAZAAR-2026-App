Pod::Spec.new do |s|
  s.name = 'indoor_map'
  s.version = '0.1.0'
  s.summary = 'UI-free Rust indoor map viewer'
  s.description = 'Shared Rust wgpu renderer, native platform views and host-owned overlays.'
  s.homepage = 'https://github.com/project-sdhs/digitech-map-3d'
  s.license = { :type => 'MIT', :file => '../LICENSE' }
  s.author = { 'project-sdhs' => 'https://github.com/project-sdhs' }
  s.source = { :git => 'https://github.com/project-sdhs/digitech-map-3d.git', :tag => "v#{s.version}" }
  s.source_files = 'Classes/**/*.{h,m}'
  s.public_header_files = 'Classes/IndoorMapPlugin.h'
  s.vendored_frameworks = 'Frameworks/IndoorMapNative.xcframework'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'
  s.frameworks = 'Metal', 'QuartzCore', 'UIKit', 'Security', 'SystemConfiguration'
  s.libraries = 'c++'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'OTHER_LDFLAGS' => '$(inherited) -ObjC', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'x86_64' }
end
