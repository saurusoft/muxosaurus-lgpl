#!/usr/bin/env bash
#
# build-ffmpeg-static.sh
#
# Builds FFmpeg 7.1.x from source as LGPL-only static universal (arm64 + x86_64)
# libraries for linking into a macOS Xcode project.
#
# Output: universal .a files in $PREFIX/lib, headers in $PREFIX/include
#
# Requirements:
#   brew install nasm pkg-config cmake autoconf automake libtool meson ninja
#
# Usage:
#   chmod +x build-ffmpeg-static.sh
#   ./build-ffmpeg-static.sh
#
# The script will create ~/ffmpeg-build-workspace/ with all sources and outputs.
# Final universal libraries land in ~/ffmpeg-build-workspace/universal/
#
set -euo pipefail

# ============================================================================
# Configuration
# ============================================================================

FFMPEG_VERSION="7.1.1"
LIBVPX_VERSION="1.15.0"
OPUS_VERSION="1.5.2"
LIBOGG_VERSION="1.3.5"
LIBVORBIS_VERSION="1.3.7"
SVTAV1_VERSION="2.3.0"
LIBWEBP_VERSION="1.5.0"

WORKSPACE="$HOME/ffmpeg-build-workspace"
ARCHS=("arm64" "x86_64")

# macOS deployment target — 14.0 matches your Xcode project
MACOSX_DEPLOYMENT_TARGET="14.0"
export MACOSX_DEPLOYMENT_TARGET

NUM_CORES=$(sysctl -n hw.ncpu)

# ============================================================================
# Helper functions
# ============================================================================

log() { printf "\n====== %s ======\n\n" "$1"; }

ensure_tool() {
    if ! command -v "$1" &>/dev/null; then
        echo "ERROR: '$1' not found. Install with: brew install $2"
        exit 1
    fi
}

download() {
    local url="$1" dest="$2"
    if [ ! -f "$dest" ]; then
        echo "Downloading $url ..."
        curl -L -o "$dest" "$url"
    fi
}

# Returns arch-specific prefix
prefix_for() { echo "$WORKSPACE/build-$1/prefix"; }

# Returns arch-specific src build dir
srcdir_for() { echo "$WORKSPACE/build-$1/src"; }

# CC flags for a given arch
cc_for() { echo "clang -arch $1"; }
cxx_for() { echo "clang++ -arch $1"; }

# Autoconf host triple — autoconf uses "aarch64" not "arm64"
host_for() {
    if [ "$1" = "arm64" ]; then
        echo "aarch64-apple-darwin"
    else
        echo "x86_64-apple-darwin"
    fi
}

# ============================================================================
# Preflight checks
# ============================================================================

log "Checking build tools"
ensure_tool nasm nasm
ensure_tool pkg-config pkg-config
ensure_tool cmake cmake
ensure_tool autoconf autoconf
ensure_tool automake automake
ensure_tool libtool libtool
ensure_tool meson meson
ensure_tool ninja ninja

# ============================================================================
# Create workspace
# ============================================================================

mkdir -p "$WORKSPACE/sources"

for arch in "${ARCHS[@]}"; do
    mkdir -p "$(prefix_for "$arch")/lib" "$(prefix_for "$arch")/include"
    mkdir -p "$(srcdir_for "$arch")"
done

mkdir -p "$WORKSPACE/universal/lib"
mkdir -p "$WORKSPACE/universal/include"

# ============================================================================
# Download sources
# ============================================================================

log "Downloading sources"

SOURCES="$WORKSPACE/sources"

download "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" \
    "$SOURCES/ffmpeg-${FFMPEG_VERSION}.tar.xz"

download "https://github.com/webmproject/libvpx/archive/refs/tags/v${LIBVPX_VERSION}.tar.gz" \
    "$SOURCES/libvpx-${LIBVPX_VERSION}.tar.gz"

download "https://downloads.xiph.org/releases/opus/opus-${OPUS_VERSION}.tar.gz" \
    "$SOURCES/opus-${OPUS_VERSION}.tar.gz"

download "https://downloads.xiph.org/releases/ogg/libogg-${LIBOGG_VERSION}.tar.xz" \
    "$SOURCES/libogg-${LIBOGG_VERSION}.tar.xz"

download "https://downloads.xiph.org/releases/vorbis/libvorbis-${LIBVORBIS_VERSION}.tar.xz" \
    "$SOURCES/libvorbis-${LIBVORBIS_VERSION}.tar.xz"

download "https://gitlab.com/AOMediaCodec/SVT-AV1/-/archive/v${SVTAV1_VERSION}/SVT-AV1-v${SVTAV1_VERSION}.tar.gz" \
    "$SOURCES/SVT-AV1-v${SVTAV1_VERSION}.tar.gz"

download "https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-${LIBWEBP_VERSION}.tar.gz" \
    "$SOURCES/libwebp-${LIBWEBP_VERSION}.tar.gz"

# ============================================================================
# Build function: libogg
# ============================================================================

build_libogg() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/libogg-${LIBOGG_VERSION}"

    log "Building libogg ($arch)"

    rm -rf "$builddir"
    tar xf "$SOURCES/libogg-${LIBOGG_VERSION}.tar.xz" -C "$(srcdir_for "$arch")"
    cd "$builddir"

    ./configure \
        --prefix="$prefix" \
        --host="$(host_for "$arch")" \
        --enable-static \
        --disable-shared \
        CC="$(cc_for "$arch")" \
        CFLAGS="-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -O2"

    make -j"$NUM_CORES"
    make install
}

# ============================================================================
# Build function: libvorbis (depends on libogg)
# ============================================================================

build_libvorbis() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/libvorbis-${LIBVORBIS_VERSION}"

    log "Building libvorbis ($arch)"

    rm -rf "$builddir"
    tar xf "$SOURCES/libvorbis-${LIBVORBIS_VERSION}.tar.xz" -C "$(srcdir_for "$arch")"
    cd "$builddir"

    PKG_CONFIG_PATH="$prefix/lib/pkgconfig" \
    ./configure \
        --prefix="$prefix" \
        --host="$(host_for "$arch")" \
        --enable-static \
        --disable-shared \
        --with-ogg="$prefix" \
        --disable-examples \
        CC="$(cc_for "$arch")" \
        CFLAGS="-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -O2" \
        LDFLAGS="-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET"

    # Strip deprecated -force_cpusubtype_ALL from all generated Makefiles
    find . -name Makefile -exec sed -i '' 's/-force_cpusubtype_ALL//g' {} +

    make -j"$NUM_CORES"
    make install
}

# ============================================================================
# Build function: libopus
# ============================================================================

build_libopus() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/opus-${OPUS_VERSION}"

    log "Building libopus ($arch)"

    rm -rf "$builddir"
    tar xf "$SOURCES/opus-${OPUS_VERSION}.tar.gz" -C "$(srcdir_for "$arch")"
    cd "$builddir"

    ./configure \
        --prefix="$prefix" \
        --host="$(host_for "$arch")" \
        --enable-static \
        --disable-shared \
        --disable-doc \
        --disable-extra-programs \
        CC="$(cc_for "$arch")" \
        CFLAGS="-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -O2"

    make -j"$NUM_CORES"
    make install
}

# ============================================================================
# Build function: libvpx
# ============================================================================

build_libvpx() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/libvpx-build"

    log "Building libvpx ($arch)"

    # Extract source
    local srcdir="$(srcdir_for "$arch")/libvpx-${LIBVPX_VERSION}"
    rm -rf "$srcdir" "$builddir"
    tar xf "$SOURCES/libvpx-${LIBVPX_VERSION}.tar.gz" -C "$(srcdir_for "$arch")"
    mkdir -p "$builddir"
    cd "$builddir"

    # libvpx uses its own target naming — must include Darwin version to target macOS (not iOS)
    # libvpx 1.15.0 only knows up to darwin23, so cap at that
    local target
    if [ "$arch" = "arm64" ]; then
        target="arm64-darwin23-gcc"
    else
        target="x86_64-darwin23-gcc"
    fi

    # libvpx needs CC in the environment, and deployment target via env var not cflags
    CC="clang" CXX="clang++" \
    "$srcdir/configure" \
        --prefix="$prefix" \
        --target="$target" \
        --enable-static \
        --disable-shared \
        --enable-vp8 \
        --enable-vp9 \
        --enable-pic \
        --disable-examples \
        --disable-tools \
        --disable-docs \
        --disable-unit-tests

    make -j"$NUM_CORES"
    make install
}

# ============================================================================
# Build function: SVT-AV1
# ============================================================================

build_svtav1() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/SVT-AV1-v${SVTAV1_VERSION}/build"

    log "Building SVT-AV1 ($arch)"

    # Extract source
    local srcdir="$(srcdir_for "$arch")/SVT-AV1-v${SVTAV1_VERSION}"
    rm -rf "$srcdir"
    tar xf "$SOURCES/SVT-AV1-v${SVTAV1_VERSION}.tar.gz" -C "$(srcdir_for "$arch")"
    mkdir -p "$builddir"
    cd "$builddir"

    # CMAKE_SYSTEM_PROCESSOR + CMAKE_SYSTEM_NAME must be set explicitly
    # so cpuinfo (SVT-AV1's bundled CPU detection) compiles the correct
    # platform-specific sources when cross-compiling on arm64 Macs.
    local sys_proc="$arch"
    if [ "$arch" = "arm64" ]; then
        sys_proc="aarch64"
    fi

    cmake -G "Unix Makefiles" \
        -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_SYSTEM_PROCESSOR:STRING="$sys_proc" \
        -DCMAKE_SYSTEM_NAME:STRING=Darwin \
        -DCMAKE_OSX_ARCHITECTURES="$arch" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$MACOSX_DEPLOYMENT_TARGET" \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DBUILD_SHARED_LIBS=OFF \
        -DBUILD_DEC=OFF \
        -DBUILD_APPS=OFF \
        -DBUILD_TESTING=OFF \
        -DCMAKE_C_COMPILER=clang \
        -DCMAKE_CXX_COMPILER=clang++ \
        ..

    make -j"$NUM_CORES"
    make install

    # On x86_64, SVT-AV1 builds cpuinfo as a separate internal library.
    # We must merge its objects into libSvtAv1Enc.a so FFmpeg can link against it.
    if [ "$arch" = "x86_64" ]; then
        local cpuinfo_objs
        cpuinfo_objs=$(find "$builddir/third_party/cpuinfo" -name "*.o" 2>/dev/null)
        if [ -n "$cpuinfo_objs" ]; then
            log "Merging cpuinfo objects into libSvtAv1Enc.a ($arch)"
            local tmpdir="$builddir/_merge_cpuinfo"
            mkdir -p "$tmpdir"
            cd "$tmpdir"
            ar x "$prefix/lib/libSvtAv1Enc.a"
            # Copy cpuinfo .o files with unique prefixed names to avoid collisions
            local i=0
            while IFS= read -r obj; do
                cp "$obj" "cpuinfo_${i}_$(basename "$obj")"
                i=$((i + 1))
            done <<< "$cpuinfo_objs"
            ar rcs "$prefix/lib/libSvtAv1Enc.a" ./*.c.o ./*.o 2>/dev/null || ar rcs "$prefix/lib/libSvtAv1Enc.a" *
            ranlib "$prefix/lib/libSvtAv1Enc.a"
            rm -rf "$tmpdir"
        fi
    fi
}

# ============================================================================
# Build function: libwebp
# ============================================================================

build_libwebp() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/libwebp-${LIBWEBP_VERSION}"

    log "Building libwebp ($arch)"

    rm -rf "$builddir"
    tar xf "$SOURCES/libwebp-${LIBWEBP_VERSION}.tar.gz" -C "$(srcdir_for "$arch")"
    cd "$builddir"

    cmake -B build \
        -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_OSX_ARCHITECTURES="$arch" \
        -DCMAKE_OSX_DEPLOYMENT_TARGET="$MACOSX_DEPLOYMENT_TARGET" \
        -DBUILD_SHARED_LIBS=OFF \
        -DWEBP_BUILD_CWEBP=OFF \
        -DWEBP_BUILD_DWEBP=OFF \
        -DWEBP_BUILD_GIF2WEBP=OFF \
        -DWEBP_BUILD_IMG2WEBP=OFF \
        -DWEBP_BUILD_VWEBP=OFF \
        -DWEBP_BUILD_WEBPINFO=OFF \
        -DWEBP_BUILD_WEBPMUX=OFF \
        -DWEBP_BUILD_EXTRAS=OFF \
        -DWEBP_BUILD_ANIM_UTILS=OFF

    cmake --build build -j"$NUM_CORES"
    cmake --install build
}

# ============================================================================
# Build function: FFmpeg
# ============================================================================

build_ffmpeg() {
    local arch="$1"
    local prefix="$(prefix_for "$arch")"
    local builddir="$(srcdir_for "$arch")/ffmpeg-${FFMPEG_VERSION}"

    log "Building FFmpeg ($arch)"

    rm -rf "$builddir"
    tar xf "$SOURCES/ffmpeg-${FFMPEG_VERSION}.tar.xz" -C "$(srcdir_for "$arch")"
    cd "$builddir"

    # Cross-compile needs --enable-cross-compile on Apple Silicon building for x86_64
    local cross_flags=""
    local as_cmd=""
    if [ "$arch" = "x86_64" ]; then
        cross_flags="--enable-cross-compile"
        as_cmd="--as=nasm"
    elif [ "$arch" = "arm64" ]; then
        cross_flags=""
        as_cmd="--as=clang"  # arm64 uses clang's built-in assembler
    fi

    PKG_CONFIG_PATH="$prefix/lib/pkgconfig" \
    ./configure \
        --prefix="$prefix" \
        --arch="$arch" \
        --cc="clang -arch $arch" \
        --cxx="clang++ -arch $arch" \
        $as_cmd \
        $cross_flags \
        --target-os=darwin \
        --extra-cflags="-I$prefix/include -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET" \
        --extra-ldflags="-L$prefix/lib -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET" \
        --extra-libs="-lpthread -lm" \
        --pkg-config-flags="--static" \
        \
        --enable-static \
        --disable-shared \
        --disable-programs \
        --disable-doc \
        --disable-debug \
        --disable-autodetect \
        \
        --enable-videotoolbox \
        --enable-audiotoolbox \
        --enable-securetransport \
        --enable-pthreads \
        --enable-zlib \
        --enable-bzlib \
        \
        --enable-libvorbis \
        --enable-libopus \
        --enable-libvpx \
        --enable-libsvtav1 \
        --enable-libwebp \
        \
        --disable-gpl \
        --disable-nonfree \
        --enable-version3 \
        \
        --enable-encoder=aac,libopus,libvorbis,pcm_s16le,pcm_s24le \
        --enable-encoder=hevc_videotoolbox,h264_videotoolbox,prores_videotoolbox \
        --enable-encoder=libvpx_vp8,libvpx_vp9,libsvtav1,libwebp \
        --enable-decoder=h264,hevc,vp8,vp9,av1,aac,ac3,eac3,mp3,flac,opus,vorbis,pcm_s16le,pcm_s24le,prores \
        --enable-decoder=h264_videotoolbox,hevc_videotoolbox \
        --enable-decoder=libvpx_vp8,libvpx_vp9 \
        --enable-decoder=webp,libvorbis,libopus \
        --enable-decoder=srt,ass,ssa,subrip,mov_text \
        --enable-muxer=mp4,matroska,webm,mov,ogg \
        --enable-demuxer=mov,matroska,avi,flv,ogg,mp3,wav,srt,ass \
        --enable-parser=h264,hevc,vp8,vp9,av1,aac,ac3,opus,vorbis \
        --enable-protocol=file,http,https,tcp \
        --enable-filter=aresample,scale,format,fps,overlay,concat,atrim,trim,volume \
        --enable-bsf=h264_mp4toannexb,hevc_mp4toannexb,aac_adtstoasc

    make -j"$NUM_CORES"
    make install
}

# ============================================================================
# Build all libraries for each architecture
# ============================================================================

for arch in "${ARCHS[@]}"; do
    log "=== Starting builds for $arch ==="

    build_libogg "$arch"
    build_libvorbis "$arch"
    build_libopus "$arch"
    build_libvpx "$arch"
    build_svtav1 "$arch"
    build_libwebp "$arch"
    build_ffmpeg "$arch"
done

# ============================================================================
# Create universal (fat) libraries with lipo
# ============================================================================

log "Creating universal libraries with lipo"

ARM64_PREFIX="$(prefix_for arm64)"
X86_PREFIX="$(prefix_for x86_64)"
UNIVERSAL="$WORKSPACE/universal"

# Copy headers from arm64 (they are arch-independent)
cp -R "$ARM64_PREFIX/include/"* "$UNIVERSAL/include/"

# Find all .a files and lipo them
for lib in "$ARM64_PREFIX/lib/"*.a; do
    libname="$(basename "$lib")"
    x86lib="$X86_PREFIX/lib/$libname"

    if [ -f "$x86lib" ]; then
        echo "lipo: $libname"
        lipo -create "$lib" "$x86lib" -output "$UNIVERSAL/lib/$libname"
    else
        echo "WARNING: $libname exists only for arm64, copying as-is"
        cp "$lib" "$UNIVERSAL/lib/$libname"
    fi
done

# Copy pkg-config files (useful for verification)
mkdir -p "$UNIVERSAL/lib/pkgconfig"
cp "$ARM64_PREFIX/lib/pkgconfig/"*.pc "$UNIVERSAL/lib/pkgconfig/" 2>/dev/null || true

# ============================================================================
# Verify
# ============================================================================

log "Verification"

echo "Universal libraries created in: $UNIVERSAL/lib/"
echo ""
echo "Libraries:"
ls -lh "$UNIVERSAL/lib/"*.a
echo ""

echo "Architecture check on libavcodec:"
lipo -info "$UNIVERSAL/lib/libavcodec.a"
echo ""

echo "Architecture check on libavformat:"
lipo -info "$UNIVERSAL/lib/libavformat.a"

# ============================================================================
# Print Xcode integration instructions
# ============================================================================

cat <<'XCODE_INSTRUCTIONS'

============================================================
 XCODE INTEGRATION
============================================================

1. HEADER SEARCH PATHS (Build Settings):
   $(HOME)/ffmpeg-build-workspace/universal/include

2. LIBRARY SEARCH PATHS (Build Settings):
   $(HOME)/ffmpeg-build-workspace/universal/lib

3. OTHER LINKER FLAGS (Build Settings):
   -lavformat -lavcodec -lswscale -lswresample -lavutil
   -lvpx -lopus -lvorbis -lvorbisenc -logg -lSvtAv1Enc -lwebp
   -lz -lbz2 -liconv -lm -lc++

4. LINKED FRAMEWORKS (Build Phases -> Link Binary With Libraries):
   VideoToolbox.framework
   CoreMedia.framework
   CoreVideo.framework
   CoreFoundation.framework
   CoreServices.framework
   AudioToolbox.framework
   Security.framework
   CoreAudio.framework

   Optional (if using avfoundation input or advanced features):
   AVFoundation.framework
   CoreImage.framework
   OpenCL.framework
   Accelerate.framework
   IOKit.framework

============================================================

XCODE_INSTRUCTIONS

log "Build complete!"
echo "Universal prefix: $UNIVERSAL"
echo ""
echo "To use in Xcode, add the paths shown above to your build settings."
