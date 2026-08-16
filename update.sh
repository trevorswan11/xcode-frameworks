#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

find_latest_sdk() {
    local platform_name="$1"
    local sdk_prefix="$2"
    local sdk_base="/Applications/Xcode.app/Contents/Developer/Platforms/${platform_name}.platform/Developer/SDKs"

    if [ ! -d "$sdk_base" ]; then
        echo "error: Xcode SDK directory not found at $sdk_base" >&2
        echo "Ensure Xcode is installed." >&2
        exit 1
    fi

    # Find the latest versioned SDK (e.g. MacOSX15.0.sdk), preferring versioned over the generic symlink
    local latest_sdk
    latest_sdk=$(ls -d "$sdk_base"/${sdk_prefix}[0-9]*.sdk 2>/dev/null | sort -V | tail -1)
    if [ -z "$latest_sdk" ]; then
        # Fall back to the generic symlink
        latest_sdk="$sdk_base/${sdk_prefix}.sdk"
    fi

    if [ ! -d "$latest_sdk" ]; then
        echo "error: No ${platform_name} SDK found in $sdk_base" >&2
        exit 1
    fi

    echo "$latest_sdk"
}

LATEST_MACOS_SDK=$(find_latest_sdk "MacOSX" "MacOSX")
LATEST_IOS_SDK=$(find_latest_sdk "iPhoneOS" "iPhoneOS")
LATEST_IOS_SIM_SDK=$(find_latest_sdk "iPhoneSimulator" "iPhoneSimulator")

echo "Detected macOS SDK: $LATEST_MACOS_SDK"
echo "Detected iOS SDK: $LATEST_IOS_SDK"
echo "Detected iOS Simulator SDK: $LATEST_IOS_SIM_SDK"

CURRENT_MACOS=$(grep "^sdk=" generate.sh | sed "s/sdk='\\(.*\\)'/\\1/")
CURRENT_IOS=$(grep "^ios_sdk=" generate.sh | sed "s/ios_sdk='\\(.*\\)'/\\1/")
CURRENT_IOS_SIM=$(grep "^ios_sim_sdk=" generate.sh | sed "s/ios_sim_sdk='\\(.*\\)'/\\1/")

echo "Current macOS SDK in generate.sh: $CURRENT_MACOS"
echo "Current iOS SDK in generate.sh: $CURRENT_IOS"
echo "Current iOS Simulator SDK in generate.sh: $CURRENT_IOS_SIM"

if [ "$CURRENT_MACOS" = "$LATEST_MACOS_SDK" ] && \
   [ "$CURRENT_IOS" = "$LATEST_IOS_SDK" ] && \
   [ "$CURRENT_IOS_SIM" = "$LATEST_IOS_SIM_SDK" ]; then
    echo "Already up to date."
    exit 0
fi

sed -i.bak \
    -e "s|^sdk=.*|sdk='$LATEST_MACOS_SDK'|" \
    -e "s|^ios_sdk=.*|ios_sdk='$LATEST_IOS_SDK'|" \
    -e "s|^ios_sim_sdk=.*|ios_sim_sdk='$LATEST_IOS_SIM_SDK'|" \
    generate.sh && rm -f generate.sh.bak

echo "Updated generate.sh. Run ./generate.sh to regenerate."
