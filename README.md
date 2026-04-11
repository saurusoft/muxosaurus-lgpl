# Muxasaurus LGPL Compliance

This repository contains the source code links, build scripts, and object files
required for LGPL compliance in [Muxasaurus](https://github.com/saurusoft/muxasaurus),
a macOS video conversion app by Saurusoft.

Muxasaurus statically links the following open-source libraries under the
**GNU Lesser General Public License (LGPL) v2.1 or later**:

| Library    | Version | Source                                                        |
|------------|---------|---------------------------------------------------------------|
| FFmpeg     | 7.1.1   | https://ffmpeg.org/releases/ffmpeg-7.1.1.tar.xz              |
| libvpx     | 1.15.0  | https://chromium.googlesource.com/webm/libvpx                 |
| SVT-AV1    | 3.0.0   | https://gitlab.com/AOMediaCodec/SVT-AV1                       |
| libopus    | 1.5.2   | https://opus-codec.org                                        |
| libogg     | 1.3.5   | https://xiph.org/ogg                                          |
| libvorbis  | 1.3.7   | https://xiph.org/vorbis                                       |
| libwebp    | 1.5.0   | https://chromium.googlesource.com/webm/libwebp                |

## What's in this repository

- **`build-ffmpeg-static.sh`** — The build script used to compile all libraries
  as universal (arm64 + x86_64) static `.a` files for macOS.
- **`object-files/`** — The `.o` object files from the Muxasaurus build, provided
  so that users may relink the application against a modified version of the
  LGPL libraries, as required by the license.

## Building from source

To rebuild the static libraries from source:

```bash
# Install dependencies
brew install nasm pkg-config cmake autoconf automake libtool meson ninja

# Run the build script
chmod +x build-ffmpeg-static.sh
./build-ffmpeg-static.sh
```

Output lands in `~/ffmpeg-build-workspace/universal/` with headers in `include/`
and static libraries in `lib/`.

## Relinking

The object files in `object-files/` can be linked against your own build of the
LGPL libraries using the following linker flags:

```
-lavformat -lavcodec -lswscale -lswresample -lavutil -lavfilter
-lvpx -lopus -lvorbis -lvorbisenc -logg -lSvtAv1Enc -lwebp
-lz -lbz2 -liconv -lm -lc++
```

Plus the following Apple frameworks:
VideoToolbox, CoreMedia, CoreVideo, CoreFoundation, CoreServices,
AudioToolbox, Security, CoreAudio.

## License

The libraries listed above are licensed under the
[GNU Lesser General Public License v2.1](LICENSE) or later.

Muxasaurus application code is proprietary and is NOT included in this repository.
