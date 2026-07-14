#!/bin/sh
set -eu

plutil -lint App/Info.plist ShareExtension/Info.plist App/Resources/PrivacyInfo.xcprivacy
grep -q 'SWIFT_VERSION = 5.0' SchoolRelay.xcodeproj/project.pbxproj
grep -q 'IPHONEOS_DEPLOYMENT_TARGET = 14.0' SchoolRelay.xcodeproj/project.pbxproj
grep -q 'guard card.status == .confirmed' App/Services/EventKitService.swift
grep -q 'showCloudConsent = true' App/Views/ImportNoticeView.swift
grep -q 'apiKey: keychain.read' App/Views/ImportNoticeView.swift
grep -q 'Keychain' App/Services/KeychainStore.swift
grep -q 'VNRecognizeTextRequest' App/Services/VisionOCRService.swift
grep -q 'group.com.appfactory.schoolrelay' ShareExtension/ShareViewController.swift
grep -q 'RevisionComparisonView' App/Views/ActionListView.swift
grep -q 'deleteAllLocalData' App/Views/SettingsView.swift
grep -q 'cards: \[ActionCard\] = \[\]' Sources/SchoolRelayCore/Models.swift
grep -q 'caregivers: \[String\] = \["我"\]' Sources/SchoolRelayCore/Models.swift
grep -q 'ImportedSourcePicker' App/Views/ImportNoticeView.swift
grep -q 'NavigationLink("编辑"' App/Views/ActionDetailView.swift
grep -q 'RevisionOriginView' App/Views/ActionDetailView.swift

if grep -REn 'sk-kimi-|ghp_[A-Za-z0-9]|MOONSHOT_API_KEY|KIMI_API_KEY' App ShareExtension Sources; then
  echo "secret pattern found in product source"
  exit 1
fi

echo "SOURCE_CONTRACT_PASS"
echo "privacy_plists=valid"
echo "swift_language=5.0"
echo "ios_deployment_target=14.0"
echo "local_ocr=present"
echo "cloud_consent_gate=present"
echo "keychain_byok=present"
echo "confirmed_eventkit_gate=present"
echo "share_extension=present"
echo "revision_arbitration=present"
echo "empty_state_has_no_seed_data=true"
echo "multi_source_selection=present"
echo "confirmed_card_reediting=present"
echo "revision_lineage=present"
echo "embedded_secret_patterns=absent"
