FROM ubuntu:26.04 AS build

RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    build-essential ca-certificates cmake ffmpeg git libgtk-3-dev libmagick++-dev \
    libopencv-dev libraw-dev libsdl2-dev ninja-build pkg-config python3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .
ARG IDIFF_VERSION
ARG JOBS=2
# Keep the Linux test configuration without video playback. FFmpeg generates fixtures.
RUN cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
        ${IDIFF_VERSION:+-DIDIFF_VERSION="$IDIFF_VERSION"} \
        -DIDIFF_WITH_IMAGEMAGICK=ON -DIDIFF_WITH_FFMPEG=OFF -DIDIFF_BUILD_TESTS=ON \
    && cmake --build build --parallel "$JOBS" \
    && ctest --test-dir build --output-on-failure --no-tests=error -j "$JOBS"

RUN version=$(sed -n 's/^IDIFF_VERSION:STRING=//p' build/CMakeCache.txt) \
    && test -n "$version" \
    && name="idiff-v${version}-linux-$(uname -m)" \
    && mkdir -p /out "$name" \
    && cp build/src/app/idiff build/src/app/idiff.png LICENSE "$name/" \
    && cp -r tools/idiff-mcp tools/idiffctl "$name/" \
    && tar -czf "/out/$name.tar.gz" "$name"

FROM scratch AS binaries
COPY --from=build /out/ /
