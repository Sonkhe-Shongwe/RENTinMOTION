# Third-party notices and source access (distribution preparation)

The MIT grant in LICENSE applies only to owner-controlled original application material. Third-party components remain under their own terms. This file is a distribution notice draft, not a declaration that all packaging requirements have been fulfilled.

## Application and assets

Original application source: https://github.com/Sonkhe-Shongwe/RentalStudio-Development/tree/35ff3e7608ce55e2d92279b9d4ff6fcd3df8e6df

Reference images: catalogue.json, ASSET_CREDITS.md and the consolidated ROYAL_GRAPHITE_REFERENCE_ATTRIBUTIONS_236.md supply the creator, source, declared licence and modification. Adapted CC BY-SA images remain subject to the applicable share-alike licence. Model references are not photographs of actual rental units. Inter OFL and Lucide licence notices remain separate.

## Qt

Dynamically linked Qt 6.10.2 libraries and runtime plugins remain under applicable Qt and third-party terms. The accompanying GPLv3 and LGPLv3 texts are from the exact Qt 6.10.2 source. Where LGPLv3 applies, recipients may replace the relevant shared libraries with compatible modified builds and reverse engineer the application as needed for debugging modifications to those libraries; the MIT application grant does not restrict this. No Qt copyright or licence notice is removed. The distribution preparation excludes the unused QML tooling/profiling plugins and Quick3DUtils; actual dependency checks and package verification are required.

Exact upstream Qt sources: https://download.qt.io/archive/qt/6.10/6.10.2/submodules/ (qtbase, qtdeclarative, qtsvg and any applicable additional module sources). Upstream source availability does not by itself establish the distributor's corresponding-source obligations; before distribution confirm matching source, any distributor modifications, build material, and equivalent access as required by applicable terms. Installed build SBOM/notices are to be retained with the candidate; review exact installed component licensing and third-party copyright texts, not just the rolling 6.10 documentation. See https://doc.qt.io/qt-6.10/licensing.html and https://www.qt.io/development/open-source-lgpl-obligations.

## MinGW and auxiliary runtimes

libgcc_s_seh-1.dll and libstdc++-6.dll: GCC runtime terms, GPLv3 with GCC Runtime Library Exception 3.1 where applicable. Determine actual compiler version and matching source; upstream GCC 13.1.0 reference https://gcc.gnu.org/releases.html and https://gcc.gnu.org/onlinedocs/libstdc++/manual/license.html. Winpthreads v11.0.0 upstream notice supplied as reference; confirm matching MinGW-w64 runtime provenance. Installed compiler notices and runtime identities are recorded separately. Do not assume all runtime DLLs share identical terms.

opengl32sw.dll: Qt-supplied Mesa llvmpipe software renderer; applicable Mesa/LLVM/other notices and actual binary provenance require confirmation. See https://wiki.qt.io/MesaLlvmpipe and https://doc.qt.io/qt-6.10/licenses-used-in-qt.html. D3Dcompiler_47.dll: Microsoft component; confirm actual redistribution-eligible origin and terms, see https://learn.microsoft.com/en-us/windows/win32/directx-sdk--august-2009-. Neither is relicensed by MIT.

## Exact notice provenance

- Qt-LGPL-3.0.txt: https://github.com/qt/qtbase/blob/v6.10.2/LICENSES/LGPL-3.0-only.txt (upstream Git blob 65c5ca88a67c30becee01c5a8816d964b03862f9).
- GPL-3.0.txt: https://github.com/qt/qtbase/blob/v6.10.2/LICENSES/GPL-3.0-only.txt (upstream Git blob 94a9ed024d3859793618152ea559a168bbcbb5e2).
- GCC-Runtime-Exception-3.1.txt: https://github.com/gcc-mirror/gcc/blob/releases/gcc-13.1.0/COPYING.RUNTIME (upstream Git blob e1b3c69c179dfaff5744ea4bf853e6b0d90c9ef9).
- Winpthreads-v11.0.0-COPYING.txt: https://github.com/mingw-w64/mingw-w64/blob/v11.0.0/mingw-w64-libraries/winpthreads/COPYING (upstream Git blob 3507701238b798b1ddbf4d5ffe16f285f4458963).

The distribution candidate remains unpublished until final notice/source compliance and verification are reconciled under DEC-055. No clean Windows or offline certification is claimed.
