#!/usr/bin/env bash
set -euo pipefail
set -x

sdk='/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX26.1.sdk'
ios_sdk='/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.1.sdk'
ios_sim_sdk='/Applications/Xcode.app/Contents/Developer/Platforms/iPhoneSimulator.platform/Developer/SDKs/iPhoneSimulator26.1.sdk'
frameworks="$sdk/System/Library/Frameworks"
includes="$sdk/usr/include"
libs="$sdk/usr/lib"

rm -rf Frameworks/
rm -rf include/
rm -rf lib/
rm -rf iphoneos/
rm -rf iphonesimulator/

mkdir -p ./Frameworks
mkdir -p ./include
mkdir -p ./lib

# General includes, removing uncommon or useless ones
cp -R $includes/ ./include
rm -rf ./include/apache2

# General libraries
mkdir -p lib/
cp $libs/libobjc.tbd ./lib/
cp $libs/libobjc.A.tbd ./lib/

# General frameworks
cp -R $frameworks/CoreFoundation.framework ./Frameworks/CoreFoundation.framework
cp -R $frameworks/Foundation.framework ./Frameworks/Foundation.framework
cp -R $frameworks/IOKit.framework ./Frameworks/IOKit.framework
cp -R $frameworks/Security.framework ./Frameworks/Security.framework
cp -R $frameworks/CoreServices.framework ./Frameworks/CoreServices.framework
cp -R $frameworks/DiskArbitration.framework ./Frameworks/DiskArbitration.framework
cp -R $frameworks/CFNetwork.framework ./Frameworks/CFNetwork.framework
cp -R $frameworks/ApplicationServices.framework ./Frameworks/ApplicationServices.framework
cp -R $frameworks/ImageIO.framework ./Frameworks/ImageIO.framework
cp -R $frameworks/Symbols.framework ./Frameworks/Symbols.framework
cp -R $frameworks/SystemConfiguration.framework ./Frameworks/SystemConfiguration.framework

# Audio frameworks
cp -R $frameworks/AudioToolbox.framework ./Frameworks/AudioToolbox.framework
cp -R $frameworks/CoreAudio.framework ./Frameworks/CoreAudio.framework
cp -R $frameworks/CoreAudioTypes.framework ./Frameworks/CoreAudioTypes.framework
cp -R $frameworks/AudioUnit.framework ./Frameworks/AudioUnit.framework
cp -R $frameworks/AVFAudio.framework ./Frameworks/AVFAudio.framework
cp -R $frameworks/CoreMIDI.framework ./Frameworks/CoreMIDI.framework

# Graphics frameworks
cp -R $frameworks/Metal.framework ./Frameworks/Metal.framework
cp -R $frameworks/OpenGL.framework ./Frameworks/OpenGL.framework
cp -R $frameworks/CoreGraphics.framework ./Frameworks/CoreGraphics.framework
cp -R $frameworks/IOSurface.framework ./Frameworks/IOSurface.framework
cp -R $frameworks/QuartzCore.framework ./Frameworks/QuartzCore.framework
cp -R $frameworks/CoreImage.framework ./Frameworks/CoreImage.framework
cp -R $frameworks/CoreVideo.framework ./Frameworks/CoreVideo.framework
cp -R $frameworks/CoreText.framework ./Frameworks/CoreText.framework
cp -R $frameworks/ColorSync.framework ./Frameworks/ColorSync.framework
cp -R $frameworks/MetalKit.framework ./Frameworks/MetalKit.framework

# Input/Windowing frameworks & deps
cp -R $frameworks/Carbon.framework ./Frameworks/Carbon.framework
cp -R $frameworks/Cocoa.framework ./Frameworks/Cocoa.framework
cp -R $frameworks/AppKit.framework ./Frameworks/AppKit.framework
cp -R $frameworks/CoreData.framework ./Frameworks/CoreData.framework
cp -R $frameworks/CloudKit.framework ./Frameworks/CloudKit.framework
cp -R $frameworks/CoreLocation.framework ./Frameworks/CoreLocation.framework
cp -R $frameworks/Kernel.framework ./Frameworks/Kernel.framework
cp -R $frameworks/GameController.framework ./Frameworks/GameController.framework

# Remove unnecessary files
find . | grep '\.swiftmodule' | xargs rm -rf
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/ndrvsupport
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/pwr_mgt
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/scsi
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/firewire
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/storage
rm -rf Frameworks/IOKit.framework/Versions/A/Headers/usb

# Trim large frameworks

# 4.9M -> 1M
cat ./Frameworks/Foundation.framework/Versions/C/Foundation.tbd | grep -v 'libswiftFoundation' > tmp
mv tmp ./Frameworks/Foundation.framework/Versions/C/Foundation.tbd

# 13M -> 368K
find ./Frameworks/Kernel.framework -type f | grep -v IOKit/hidsystem | xargs rm -rf

# 29M -> 28M
find . | grep '\.apinotes' | xargs rm -rf
find . | grep '\.r' | xargs rm -rf
find . | grep '\.modulemap' | xargs rm -rf

# 668K
rm ./Frameworks/OpenGL.framework/Versions/A/Libraries/libLLVMContainer.tbd

# 672K
rm ./Frameworks/OpenGL.framework/Versions/A/Libraries/3425AMD/libLLVMContainer.tbd

# 444K
rm ./Frameworks/CloudKit.framework/Versions/A/CloudKit.tbd

# Remove broken symlinks
find . -type l ! -exec test -e {} \; -print | xargs rm

# Replace symlinks with their actual file contents
dir=Frameworks
tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
rm -rf tmp tmp.tar

dir=include
tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
rm -rf tmp tmp.tar

dir=lib
tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
rm -rf tmp tmp.tar

# Now that /Versions/Current symlinks are realized, we no longer need the duplicate
find Frameworks | grep '/Versions/A/' | xargs rm -rf
find Frameworks | grep '/Versions/C/' | xargs rm -rf

# iOS SDKs (iphoneos + iphonesimulator)
copy_ios_sdk() {
    local src_sdk="$1"   # path to .sdk
    local dest_dir="$2"  # iphoneos or iphonesimulator
    local frameworks="$src_sdk/System/Library/Frameworks"
    local includes="$src_sdk/usr/include"
    local libs="$src_sdk/usr/lib"

    mkdir -p "$dest_dir/Frameworks"
    mkdir -p "$dest_dir/include"
    mkdir -p "$dest_dir/lib"

    # System includes
    cp -R "$includes/" "$dest_dir/include"

    # libobjc
    cp "$libs/libobjc.tbd" "$dest_dir/lib/" 2>/dev/null || true
    cp "$libs/libobjc.A.tbd" "$dest_dir/lib/" 2>/dev/null || true

    # libSystem (required by the Zig linker)
    cp "$libs/libSystem.tbd" "$dest_dir/lib/" 2>/dev/null || true
    cp "$libs/libSystem.B.tbd" "$dest_dir/lib/" 2>/dev/null || true

    # Core / Foundation
    cp -R "$frameworks/Foundation.framework"       "$dest_dir/Frameworks/Foundation.framework"
    cp -R "$frameworks/CoreFoundation.framework"   "$dest_dir/Frameworks/CoreFoundation.framework"
    cp -R "$frameworks/CFNetwork.framework"        "$dest_dir/Frameworks/CFNetwork.framework"
    cp -R "$frameworks/Security.framework"         "$dest_dir/Frameworks/Security.framework"
    cp -R "$frameworks/CoreServices.framework"     "$dest_dir/Frameworks/CoreServices.framework"
    cp -R "$frameworks/ImageIO.framework"          "$dest_dir/Frameworks/ImageIO.framework"
    cp -R "$frameworks/Symbols.framework"          "$dest_dir/Frameworks/Symbols.framework"
    cp -R "$frameworks/SystemConfiguration.framework" "$dest_dir/Frameworks/SystemConfiguration.framework"

    # UI
    cp -R "$frameworks/UIKit.framework"            "$dest_dir/Frameworks/UIKit.framework"

    # Audio
    cp -R "$frameworks/AudioToolbox.framework"     "$dest_dir/Frameworks/AudioToolbox.framework"
    cp -R "$frameworks/CoreAudio.framework"        "$dest_dir/Frameworks/CoreAudio.framework"
    cp -R "$frameworks/CoreAudioTypes.framework"   "$dest_dir/Frameworks/CoreAudioTypes.framework"
    cp -R "$frameworks/AudioUnit.framework"        "$dest_dir/Frameworks/AudioUnit.framework"
    cp -R "$frameworks/AVFAudio.framework"         "$dest_dir/Frameworks/AVFAudio.framework"
    cp -R "$frameworks/CoreMIDI.framework"         "$dest_dir/Frameworks/CoreMIDI.framework"

    # Graphics
    cp -R "$frameworks/Metal.framework"            "$dest_dir/Frameworks/Metal.framework"
    cp -R "$frameworks/MetalKit.framework"         "$dest_dir/Frameworks/MetalKit.framework"
    cp -R "$frameworks/CoreGraphics.framework"     "$dest_dir/Frameworks/CoreGraphics.framework"
    cp -R "$frameworks/QuartzCore.framework"       "$dest_dir/Frameworks/QuartzCore.framework"
    cp -R "$frameworks/CoreImage.framework"        "$dest_dir/Frameworks/CoreImage.framework"
    cp -R "$frameworks/CoreVideo.framework"        "$dest_dir/Frameworks/CoreVideo.framework"
    cp -R "$frameworks/CoreText.framework"         "$dest_dir/Frameworks/CoreText.framework"
    cp -R "$frameworks/ColorSync.framework"        "$dest_dir/Frameworks/ColorSync.framework"

    # Misc app-level dependencies of the above
    cp -R "$frameworks/CoreData.framework"         "$dest_dir/Frameworks/CoreData.framework"
    cp -R "$frameworks/CloudKit.framework"         "$dest_dir/Frameworks/CloudKit.framework"
    cp -R "$frameworks/CoreLocation.framework"     "$dest_dir/Frameworks/CoreLocation.framework"
    cp -R "$frameworks/GameController.framework"   "$dest_dir/Frameworks/GameController.framework"

    # Transitive dependencies of UIKit / CoreImage / Metal etc. headers.
    cp -R "$frameworks/IOSurface.framework"        "$dest_dir/Frameworks/IOSurface.framework"
    cp -R "$frameworks/OpenGLES.framework"         "$dest_dir/Frameworks/OpenGLES.framework"
    cp -R "$frameworks/UserNotifications.framework" "$dest_dir/Frameworks/UserNotifications.framework"
    cp -R "$frameworks/FileProvider.framework"     "$dest_dir/Frameworks/FileProvider.framework"

    # Strip Swift modules + apinotes + r files + modulemaps + .DS_Store (parity with macOS bundle)
    find "$dest_dir" | grep '\.swiftmodule' | xargs rm -rf || true
    find "$dest_dir" | grep '\.apinotes' | xargs rm -rf || true
    find "$dest_dir" | grep '\.r$' | xargs rm -rf || true
    find "$dest_dir" | grep '\.modulemap' | xargs rm -rf || true

    # Strip `$ld$previous$.../usr/lib/swift/libswift*.dylib$...$` symbol-redirect lines from
    # every .tbd. These exist only to redirect Swift-built binaries to Apple's stub Swift
    # dylibs and are useless to Zig consumers. They dominate the .tbd sizes — e.g.
    # `Foundation.tbd` shrinks from ~6.2 MB to ~150 KB and `UIKit.tbd` from ~2.2 MB to
    # ~370 KB.
    while IFS= read -r tbd; do
        grep -v 'libswift' "$tbd" > "$tbd.tmp" && mv "$tbd.tmp" "$tbd"
    done < <(find "$dest_dir" -type f -name '*.tbd')

    # Run the same symlink-handling dance as the macOS bundle above so this directory contains
    # zero symlinks.
    (
        cd "$dest_dir"

        # Remove broken symlinks (tar -h below would otherwise fail to dereference them).
        find . -type l ! -exec test -e {} \; -print | xargs rm

        # Replace symlinks with their actual file contents.
        dir=Frameworks
        tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
        rm -rf tmp tmp.tar

        dir=include
        tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
        rm -rf tmp tmp.tar

        dir=lib
        tar -hcf tmp.tar $dir && rm -rf $dir && mkdir tmp && tar -xf tmp.tar
        rm -rf tmp tmp.tar

        # Now that /Versions/Current symlinks are realized, we no longer need the duplicate.
        # (iOS frameworks don't have Versions/ on disk, but run the same prune as macOS for
        # parity in case Apple adds it in a future SDK.)
        find Frameworks | grep '/Versions/A/' | xargs rm -rf || true
        find Frameworks | grep '/Versions/C/' | xargs rm -rf || true
    )
}

copy_ios_sdk "$ios_sdk"     iphoneos
copy_ios_sdk "$ios_sim_sdk" iphonesimulator
