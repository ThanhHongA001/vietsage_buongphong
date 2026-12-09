#!/bin/bash
set -e

echo "=== Đang chuẩn bị môi trường build iOS cho VietSageBuongPhong ==="
flutter pub get
flutter analyze

echo "=== Đang build bản phát hành iOS (Release) ==="
flutter build ios --release --no-codesign

echo "=== Đang đóng gói file IPA ==="
cd build/ios/iphoneos
rm -rf Payload VietSageBuongPhong.ipa
mkdir Payload
cp -r Runner.app Payload/
zip -r "VietSageBuongPhong.ipa" Payload

mkdir -p ../../../output_ios
mv VietSageBuongPhong.ipa ../../../output_ios/

echo "=========================================================="
echo "SUCCESS: Đã tạo file IPA thành công tại output_ios/VietSageBuongPhong.ipa"
echo "=========================================================="
