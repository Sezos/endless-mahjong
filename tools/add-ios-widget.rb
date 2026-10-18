# Adds the iOS home-screen widget (ios/TodayBoardWidget) to the Xcode project. Run once, after Badral has:
#   1. registered the App Group group.dev.badral.endlessmahjong (developer.apple.com > Identifiers > App Groups),
#   2. enabled App Groups (with that group) on dev.badral.endlessmahjong and dev.badral.endlessmahjong.TodayBoardWidget,
#   3. given the App Store Connect API key "Access to Certificates, Identifiers & Profiles" (or Admin),
# so automatic signing can make the profiles. Also restore ios/Runner/Runner.entitlements (App Group) first.
#   GEM_HOME=$(ruby -e 'print Gem.user_dir') ruby tools/add-ios-widget.rb
require 'xcodeproj'
proj = Xcodeproj::Project.open('ios/Runner.xcodeproj')
abort 'already added' if proj.targets.any? { |t| t.name == 'TodayBoardWidget' }
runner = proj.targets.find { |t| t.name == 'Runner' }
w = proj.new_target(:app_extension, 'TodayBoardWidget', :ios, '15.0', nil, :swift)
grp = proj.main_group.new_group('TodayBoardWidget', 'TodayBoardWidget')
src = grp.new_file('TodayBoardWidget.swift')
grp.new_file('Info.plist')
grp.new_file('TodayBoardWidget.entitlements')
w.add_file_references([src])
%w[WidgetKit SwiftUI].each { |fw| w.add_system_framework(fw) }
flutter_cfg = { 'Debug' => 'Flutter/Debug.xcconfig', 'Release' => 'Flutter/Release.xcconfig', 'Profile' => 'Flutter/Release.xcconfig' }
xc = proj.files.select { |f| f.path =~ /Flutter\/(Debug|Release)\.xcconfig$/ }
w.build_configurations.each do |c|
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'dev.badral.endlessmahjong.TodayBoardWidget'
  s['INFOPLIST_FILE'] = 'TodayBoardWidget/Info.plist'
  s['CODE_SIGN_ENTITLEMENTS'] = 'TodayBoardWidget/TodayBoardWidget.entitlements'
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['DEVELOPMENT_TEAM'] = 'M3GU752FHV'
  s['SWIFT_VERSION'] = '5.0'
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = '15.0'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SKIP_INSTALL'] = 'YES'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  want = flutter_cfg[c.name]
  ref = xc.find { |f| f.path.end_with?(want.split('/').last) }
  c.base_configuration_reference = ref if ref
end
runner.build_configurations.each { |c| c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements' }
proj.main_group['Runner'].new_file('Runner.entitlements') rescue nil
runner.add_dependency(w)
embed = runner.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' } || runner.new_copy_files_build_phase('Embed Foundation Extensions')
embed.symbol_dst_subfolder_spec = :plug_ins
bf = embed.add_file_reference(w.product_reference, true)
bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
# The embed phase must run before Flutter's "Thin Binary" script, or Xcode reports a dependency cycle.
phases = runner.build_phases
thin = phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin
  phases.delete(embed)
  phases.insert(phases.index(thin), embed)
end
proj.save
puts 'added TodayBoardWidget'
