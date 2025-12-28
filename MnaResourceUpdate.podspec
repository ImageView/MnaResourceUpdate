Pod::Spec.new do |s|
  s.name             = "MnaResourceUpdate"
  s.version          = "0.0.5"
  s.summary          = "MnaResourceUpdate for Mna"
  s.homepage         = "https://github.com/asherluo"
  s.license      = { :type => "MIT", :file => "LICENSE" }
  s.author           = { "asherluo" => "asherluo@tencent.com" }
  s.source           = { :git => "https://git.woa.com/MNA-iOS/MnaResourceUpdate.git", :tag => s.version,:branch => 'master'}
  s.platform     = :ios, '11.0'
  s.requires_arc = true
  s.static_framework = true 
  s.source_files  = "MnaResourceUpdate/Classes/**/*"
  
  s.dependency 'SSZipArchive'
  s.dependency 'MnaNetwork'

  s.module_name = 'MnaResourceUpdate'
  
end
