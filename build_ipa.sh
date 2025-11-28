#!/bin/bash

# Build script for Sorayomi-swift IPA (unsigned)

set -e

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$PROJECT_DIR/build"
ARCHIVE_PATH="$BUILD_DIR/Sorayomi.xcarchive"
IPA_PATH="$BUILD_DIR/Sorayomi.ipa"

echo "🚀 Building Sorayomi-swift..."
echo "Project directory: $PROJECT_DIR"

# Clean previous builds
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

# Generate Xcode project using xcodegen
cd "$PROJECT_DIR"

if ! command -v xcodegen &> /dev/null; then
    echo "❌ xcodegen not found. Please install it with: brew install xcodegen"
    exit 1
fi

echo "📝 Generating Xcode project..."
xcodegen generate

echo "✅ Xcode project generated"

# Build the app
echo "📦 Building app..."
xcodebuild build \
    -project Sorayomi.xcodeproj \
    -scheme Sorayomi \
    -sdk iphoneos \
    -configuration Release \
    -derivedDataPath "$BUILD_DIR/DerivedData" \
    CODE_SIGN_IDENTITY="" \
    CODE_SIGNING_REQUIRED=NO \
    CODE_SIGNING_ALLOWED=NO

echo "✅ App built"

# Export IPA
echo "📱 Exporting IPA..."
mkdir -p "$BUILD_DIR/Payload"
cp -r "$BUILD_DIR/DerivedData/Build/Products/Release-iphoneos/Sorayomi.app" "$BUILD_DIR/Payload/"

cd "$BUILD_DIR"
zip -qr Sorayomi.ipa Payload

echo "✅ IPA created at: $IPA_PATH"
ls -lh "$IPA_PATH"
echo "🎉 Build complete!"

