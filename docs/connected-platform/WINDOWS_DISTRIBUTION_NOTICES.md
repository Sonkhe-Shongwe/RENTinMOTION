# RENTinMOTION 2.0.4 | Windows distribution notices

## Application and assets

The MIT licence covers the owner-controlled RENTinMOTION code. Third-party components retain their own terms. The [exact application source](https://github.com/Sonkhe-Shongwe/RENTinMOTION/tree/5cbe3203c87c0044e23285cf0fe0b8f328be9074) is available with the [application licence](../../LICENSE). The Windows package retains the Lucide notice and the reference-image author, source, licence and adaptation records. Vehicle photographs illustrate the models. The Inter font trial is disabled in this build. [Asset credits](../ASSET_CREDITS.md)

## Runtime components

- **Qt 6.10.2** is dynamically linked. The installed build's Qt Base, Qt Declarative and Qt SVG supply the runtime libraries, QML modules and plugins. Applicable terms and component-level attributions are included in the package's `notices` directory, alongside upstream licence texts and the installed kit's software bills of materials. The source companion includes these exact Qt module releases and Qt Shader Tools source for building the matching Qt configuration. [Qt open-source obligations](https://www.qt.io/development/open-source-lgpl-obligations)
- **GCC 13.1.0 and MinGW-w64 v11.x** supply `libgcc_s_seh-1.dll`, `libstdc++-6.dll` and `libwinpthread-1.dll`. The accompanying GCC GPLv3 and Runtime Library Exception texts, MinGW-w64 runtime notices and Winpthreads terms apply to their respective components. The source companion contains GCC 13.1.0, the MinGW-W64-builds recipe and GCC patches at `7ff96692a8032d893781523b311ac9b6cbbda0a1`, and the MinGW-w64 `v11.x` snapshot at `c3e587c067a00a561899d49d3e63a659e38802ec`. It also contains the installed toolchain build information. [GCC runtime licence](https://gcc.gnu.org/onlinedocs/libstdc++/manual/license.html) · [MinGW build recipe](https://github.com/niXman/mingw-builds/tree/7ff96692a8032d893781523b311ac9b6cbbda0a1)
- **Windows system libraries** provide the Schannel HTTPS backend and the operating system shader compiler on Windows 11 x64. The public package omits the separately bundled shader compiler, Mesa software OpenGL library, QML profiling and debugger plugins, Qt Quick 3D helper, OpenSSL plugin and unused database drivers. SQLite remains packaged.

## Source access and replacing libraries

The [GitHub release](https://github.com/Sonkhe-Shongwe/RENTinMOTION/releases/tag/v2.0.4) provides the source companion archive free of charge alongside the installer. The source companion preserves the original source archives, Qt build options and summaries, the MinGW build recipe and the compiler runtime patch inputs.

You may modify the LGPL components, replace the relevant shared libraries with ABI-compatible builds, and reverse engineer the application as needed to debug modifications to those libraries. To run with a modified runtime, extract the inner `RENTinMOTION-2.0.4.zip` to a separate writable folder. Replace the relevant DLLs and companion plugins there and run `RENTinMOTION.exe` directly. Use `--connected` for the rental desk or `--persistent-sqlite-demo` for the persistent local workspace. The installer and updater verify release files and expect the original payload for installation or rollback. Keep modified libraries in the separate copy.
