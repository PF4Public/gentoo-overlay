# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# Must be set BEFORE inherit (electron-r1 reads them at inherit time):
ELECTRON_COMPAT=( 45 )
ELECTRON_SLOT_DEFAULT="45"

inherit desktop electron-r1 rust xdg-utils

DESCRIPTION="Next-gen IDE for parallel agentic development"
HOMEPAGE="https://github.com/stablyai/orca"
LICENSE="MIT"
SLOT="0"

REPO="https://github.com/stablyai/orca"

# build-online: the build downloads the pnpm store over the network. Default
# on, like element-desktop, because an offline install is not implemented.
# wayland: build + bundle the native Wayland clipboard helper
# (orca-wayland-clipboard), a temporary workaround for Electron #54645 that
# only runs on native Wayland (never on X11/mac/Windows). Default off, matching
# dev-util/electron; enable it on Wayland sessions to ship the helper.
IUSE="+build-online wayland"

if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="${REPO}.git"
else
	KEYWORDS="~amd64 ~arm64"
	SRC_URI="${REPO}/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
fi

BDEPEND="
	$(electron_gen_dep)
	>=net-libs/nodejs-24[npm]
	${RUST_DEPEND}
	wayland? ( dev-libs/wayland )
"

DEPEND="
	wayland? ( dev-libs/wayland )
"

# Runtime deps for the bundled "orca serve" / computer-use features, beyond
# what the electron runtime already provides.
RDEPEND="
	$(electron_gen_dep)
	app-crypt/libsecret
	sys-apps/ripgrep
	dev-python/pygobject:3
	sys-apps/util-linux
	wayland? ( dev-libs/wayland x11-libs/gtk+ )
	x11-base/xorg-server[xvfb]
	x11-misc/xdotool
	x11-misc/xclip
"

RESTRICT="mirror build-online? ( network-sandbox )"

src_prepare() {
	electron-r1_env_setup
	default

	# Upstream's electron-builder config (config/electron-builder.config.cjs)
	# runs CI-only verification hooks even for a `--dir` (unpack) build:
	#   beforePack: dark-build / native-variant / bundled-ripgrep / bun-AOT-runtime
	#               / process-host / orcad-template / mobile-web assertions, and
	#               the Docker-built native helpers (Wayland clipboard,
	#               provider-exec, journal file-lock, worktree-cow-clone,
	#               orca-sidecar, orca-terminal-host).
	#   afterPack:  verifyLinuxGlibcFloor (hard-fails if any bundled native
	#               binary, e.g. node-pty's pty.node, needs glibc > 2.31), the
	#               Wayland helper finalize, the precompiled main compile-cache
	#               generation (the overlay's electron 45.5.0 runtime embeds node
	#               v24.22.3, whose uid-split compile cache cannot satisfy the
	#               generator's version-tag pattern — see the patch), and
	#               main-runtime-deps / skills-CLI / daemon-boot / plugin /
	#               web-client checks.
	# A native Gentoo build links the host glibc, so a locally-compiled
	# pty.node requires GLIBC_2.34+ and the 2.31 floor check fails. Upstream
	# builds the native pieces inside Docker against Ubuntu 20.04 to hit that
	# floor. Those hooks are CI guards for the AppImage, not Gentoo runtime
	# requirements, so relax them (0001).
	# main additionally gained a verifyPackagedPluginTypings call beside the
	# plugin-resources check 0001 removes; strip it first so the hunk context
	# matches on both trees (a no-op where the line is absent).
	# r7 re-derives the beforePack hunk onto the current tree (upstream
	# reformatted the assertNotDarkBuild block there, adding the out/cli dir);
	# the remaining hunks are unchanged in substance. Only the live ebuild
	# consumes the drift-fix revisions — the release ebuilds stay pinned to r2,
	# whose context matches their tag tarballs.
	sed -i '/^    verifyPackagedPluginTypings(resourcesDir)$/d' \
		config/electron-builder.config.cjs || die
	patch -p1 -i "${FILESDIR}/relax-ci-verification-hooks-r7.patch" || die

	# The Wayland clipboard helper is only used on native Wayland. Without the
	# flag, strip its extraResources entry so electron-builder does not fail on
	# the missing file (0002). With the flag the helper is built natively below.
	if ! use wayland; then
		patch -p1 -i "${FILESDIR}/strip-wayland-clipboard-r1.patch" || die
	fi

	# Honor an explicit ORCA_BUILD_COMMIT env in resolveBuildSourceCommit() (0003);
	# src_compile pins the source commit (git HEAD for this live build, tracking
	# each update) so the app's skill installs resolve to this build.
	patch -p1 -i "${FILESDIR}/honor-build-commit-env.patch" || die

	# 1.4.280+ pins Electron 45; the clipboard code uses the native W3C
	# ClipboardItem API (clipboard-formats.ts), so the 43-era compat shim
	# (electron-clipboard-api) that bridged the legacy surface onto the 44/45
	# slots is no longer needed and is not applied.

	# Disable the update machinery end to end. The in-app auto-updater
	# (electron-updater) feeds from the GitHub releases and polls on an interval,
	# on resume, and on window focus, then nags; on an unpacked (non-AppImage)
	# install it classifies the package type as "unusable" and can never install,
	# so it only adds feed phone-home and nags — make setupAutoUpdater() a no-op
	# (the same state as the !app.isPackaged / dev early-return). The update
	# settings then default to off as well: upstream defaults a fresh profile to
	# auto (Orca itself) and remind-then-auto (the agent CLIs, the latter flipping
	# itself on after a "first day" without any consent), while here updates are
	# managed by portage or the user — a profile that never chose a mode resolves
	# to 'off' (the shared resolvers), the first-day default-on timer and its
	# announcement card go inert, and the two settings rows show Off selected with
	# the other options greyed until the user explicitly picks one. Stored choices
	# are untouched.
	patch -p1 -i "${FILESDIR}/disable-updates.patch" || die

	# The star-nag service pops a "star Orca on GitHub" card once the agent-spawn
	# threshold is crossed (re-asking after a 3-day cooldown on each dismissal) and
	# spends a one-time "agent value moment" ask after clean runs, both gated by a
	# GitHub starred check. The Settings → General "Star" action and the
	# landing-screen star button are the quiet mentions that remain, so make the
	# popups inert: start() no longer subscribes to agent spawns (no threshold nag,
	# no per-spawn starred check), prepareAgentValueMoment() reports skipped, and
	# broadcastShow() — the funnel every display path lands in — never shows, so no
	# star-nag:show event is ever sent (the forceShow IPC included). The star
	# buttons' star-nag:complete IPC keeps working.
	patch -p1 -i "${FILESDIR}/disable-star-nag.patch" || die

	# Upstream defaults fresh desktop installs to telemetry opted-in (the cohort
	# migration stamps optedIn: true when the profile file did not exist before;
	# upgraded profiles fail closed to a pending banner instead). Flip the
	# fresh-install cohort default to false so a new profile shares nothing until
	# the user opts in via Settings → Privacy. Stored choices are untouched, and
	# orcad/server profiles already leave the flag unset. A code patch (rather
	# than an ORCA_TELEMETRY_DISABLED=1 launcher env var) so an upstream
	# restructuring of the migration fails the build loudly instead of silently
	# re-enabling sharing.
	patch -p1 -i "${FILESDIR}/disable-telemetry-by-default.patch" || die

	# On slow disks (spinning root), a 700+ MB model cold-loads in minutes, far
	# beyond the 60 s start timeout that fails the dictation while the worker
	# would have finished loading anyway. Give the start timeout a 5-minute
	# budget and raise the renderer's buffered-audio cap to cover it
	# (32 MiB ~ 8.5 min at 16 kHz Float32) (0005).
	patch -p1 -i "${FILESDIR}/speech-slow-model-load.patch" || die

	# System-electron layout: only the main process pins process.resourcesPath
	# to the install dir (resources-path-override.cjs via the launcher's
	# --require). In the other app processes — notably the usage stats
	# UtilityProcess — it still reports the electron dist's resources dir, so
	# the asar-based worker entry lookup misses and usage scans fail with
	# "worker spawn failed". Make the resolver fall back to the module-relative
	# path (the virtual asar dir) when the resourcesPath candidate is absent.
	# r2 re-derives the import hunk onto the current tree (upstream moved the
	# app-lifecycle import to the #shared alias); the fallback logic is
	# unchanged. Only the live ebuild consumes the drift-fix revisions —
	# 1.4.282 stays on the bare patch, whose context matches its tag tarball.
	patch -p1 -i "${FILESDIR}/worker-entry-path-resources-fallback-r2.patch" || die

	# The native helper manifests enable the unstable trim-paths profile feature
	# (upstream comment: "needs Cargo 1.101+"); the tree's cargo is older and fails
	# to parse the manifests, so drop the key - it only trims build-machine paths
	# out of the shipped binaries.
	sed -i '/^trim-paths = /d' native/*/Cargo.toml || die

	# terminal-host uses slice::split_once, stabilized only in Rust 1.101 while the
	# tree's rustc is older; gate the feature at the crate root and build through
	# the bootstrap channel (RUSTC_BOOTSTRAP=1 in src_compile) until the tree's
	# rust catches up - the same uneasy alliance the cromite ebuild makes.
	sed -i '1i #![feature(slice_split_once)]' \
		native/orca-terminal-host/src/main.rs || die
}

src_compile() {
	electron-r1_env_setup
	# Pin the source ref (0003 makes the build honor this) so the app's skill
	# installs clone a ref that exists on the remote: the live (9999) build uses
	# the main branch, releases the version tag (v${PV}), which points at the exact
	# commit the build was made from. A bare commit SHA cannot be git-cloned.
	if [[ ${PV} = *9999* ]]; then
		export ORCA_BUILD_COMMIT=main
	else
		export ORCA_BUILD_COMMIT="v${PV}"
	fi

	# The overlay has no dev-util/pnpm; install it from npm into the build
	# sandbox, mirroring the opencode/element approach.
	einfo "Installing node_modules"
	OLD_PATH=$PATH
	PATH="$T/pnpm/node_modules/.bin:$PATH"
	export PATH
	mkdir "$T/pnpm" || die
	pushd "$T/pnpm" > /dev/null || die
		npm init -y || die
		npm install pnpm || die
	popd > /dev/null || die
	einfo "Using node $(node --version) and pnpm $(pnpm --version) ($(command -v pnpm))"
	# Frozen: the main build's byte-budget ratchets (config/build-plugins/) are
	# sized against the lockfile-pinned dependency versions orca's CI builds
	# with; floating resolution grows the worker closures past them. Main's CI
	# enforces lockfile sync, so a frozen install cannot desync on this branch.
	pnpm install --frozen-lockfile || die

	# The mobile web app is a separate pnpm workspace (mobile/ carries its own
	# lockfile) that the desktop serves; install it so build:mobile-web can
	# resolve react-native-web / expo-router.
	pushd mobile > /dev/null || die
		# frozen for the same reason as the root install above
		pnpm install --frozen-lockfile || die
	popd > /dev/null || die

	# Build the JS targets: CLI, electron-vite bundles (main/preload/renderer),
	# web + mobile web. (= upstream build:desktop:assets minus the WSL-only
	# build:wsl-guest, which is irrelevant on native Linux.)
	pnpm run build:release:javascript || die

	# node-pty is rebuilt against Electron by the install postinstall hook and
	# again by electron-builder's beforeBuild hook (@electron/rebuild, using
	# ELECTRON_DIST from electron-r1). The upstream build:native step only builds
	# the Wayland helper on Linux (via Docker), so it is not run here.

	# Build the native Wayland clipboard helper natively (upstream compiles it in
	# Docker only to force an old glibc floor, which is irrelevant on Gentoo). It
	# is placed where the config's extraResources entry expects it.
	if use wayland; then
		local arch
		[[ ${CHOST} == *aarch64* ]] && arch=arm64 || arch=x64
		local helperdir="native/wayland-clipboard/.build/${arch}"
		mkdir -p "${helperdir}" || die
		einfo "Building the Wayland clipboard helper natively"
		gcc -O2 -fPIE -pie -Wl,-z,relro,-z,now \
			native/wayland-clipboard/wayland-clipboard.c \
			native/wayland-clipboard/x11-clipboard-publisher.c \
			-ldl -o "${helperdir}/orca-wayland-clipboard" || die
		chmod 0755 "${helperdir}/orca-wayland-clipboard" || die
	fi

	# Build the journal-file-lock helper natively (upstream compiles it in Docker
	# only to force an old glibc floor, which is irrelevant on Gentoo). It is a
	# single dependency-free C file that safely locks/retires the agent-session-
	# journal SQLite DB; the config's extraResources entry ships it to
	# resources/bin. Always built, unlike the Wayland helper which is
	# Wayland-session-specific.
	local arch
	[[ ${CHOST} == *aarch64* ]] && arch=arm64 || arch=x64
	local jfldir="native/journal-file-lock/.build/${arch}"
	mkdir -p "${jfldir}" || die
	einfo "Building the journal-file-lock helper natively"
	gcc -O2 -fPIE -pie -Wl,-z,relro,-z,now \
		native/journal-file-lock/main.c \
		-o "${jfldir}/journal-file-lock" || die
	chmod 0755 "${jfldir}/journal-file-lock" || die

	# Build the terminal-host PTY helper natively (upstream compiles it in Docker
	# only to force an old glibc floor, which is irrelevant on Gentoo). It is a
	# small standalone Rust crate (native/orca-terminal-host, own Cargo.lock;
	# serde/serde_json/libc closure) that afterPack hard-requires in
	# resources/bin, and extraResources stages it from .build/linux-<arch>/.
	# cargo fetches the crate closure from crates.io like the pnpm store, so it
	# rides the same build-online network access as the rest of the build; the
	# rust eclass's pkg_setup puts the selected toolchain on PATH.
	local thdir="native/orca-terminal-host"
	local thbuild="${thdir}/.build/linux-${arch}"
	mkdir -p "${thbuild}" || die
	einfo "Building the terminal-host helper natively"
	pushd "${thdir}" > /dev/null || die
		CARGO_HOME="${T}/cargo-home" RUSTC_BOOTSTRAP=1 cargo build --release || die
	popd > /dev/null || die
	cp "${thdir}/target/release/orca-terminal-host" "${thbuild}/orca-terminal-host" || die
	chmod 0755 "${thbuild}/orca-terminal-host" || die

	# electron-builder must run with the SYSTEM node: the electron runtime's
	# node wrapper breaks its yargs ("Unknown argument"). With pnpm,
	# node_modules/.bin/electron-builder is a shell shim, so run the real CLI
	# entry (node_modules/electron-builder/cli.js) directly.
	# --dir: build the unpacked app only (src_install consumes
	# dist/linux-unpacked/resources), so no AppImage/deb/rpm targets and no
	# 7zip/fpm downloads either.
	# --publish=never: suppress implicit publishing triggered by CI detection.
	# --config.electronDist: package against the system electron runtime
	# (see electron-r1) instead of downloading the Electron dist zip.
	/usr/bin/node node_modules/electron-builder/cli.js \
		--config config/electron-builder.config.cjs \
		--dir --publish=never \
		--config.electronDist="${ELECTRON_DIST}" || die
}

src_install() {
	electron-r1_env_setup
	# electron-builder --dir produced dist/linux-unpacked/. Its resources/
	# holds app.asar, app.asar.unpacked (native addons), and the extraResources
	# (CLI shim, ripgrep, runtime node_modules, ...). We do NOT ship the
	# bundled Electron runtime (orca-ide, *.pak, lib*.so, locales/) — the
	# launcher below runs the system electron from electron-r1.
	local mydir="/usr/$(get_libdir)/orca"

	insinto "${mydir}"
	doins -r dist/linux-unpacked/resources/* || die

	# Pin process.resourcesPath to the install dir at runtime; see the file.
	doins "${FILESDIR}/resources-path-override.cjs" || die

	local arch
	[[ ${CHOST} == *aarch64* ]] && arch=arm64 || arch=x64

	# The app resolves rg as <resourcesPath>/ripgrep/<os>-<arch>/rg and never
	# falls back to a PATH rg in a packaged install, so the bundled
	# multi-platform set becomes a shim to the system ripgrep.
	rm -rf "${ED}${mydir}/ripgrep" || die
	local rgshim="${ED}${mydir}/ripgrep/linux-${arch}/rg"
	mkdir -p "$(dirname "${rgshim}")" || die
	cp "${FILESDIR}/ripgrep-shim" "${rgshim}" || die

	# Launcher: run the app.asar with the selected system electron slot,
	# forwarding user flags from ~/.config/orca-flags.conf. The template
	# carries the whole script (flags reader + exec line) with the @ELECTRON@,
	# @ELECTRON_BIN@ and @MYDIR@ placeholders; one sed renders them into the
	# install destination — substitution and placement in a single command. The
	# template also adds the #!/bin/bash shebang the assembled script never had
	# (the reader needs bash for mapfile; direct execution previously relied on
	# the ENOEXEC shell fallback).
	local launcher="${mydir}/orca-ide"
	sed -e "s|@ELECTRON@|orca|g" \
		-e "s|@ELECTRON_BIN@|/usr/$(get_libdir)/electron-${ELECTRON_SLOT}/electron|g" \
		-e "s|@MYDIR@|${mydir}|g" \
		"${FILESDIR}/orca-ide-launcher" > "${ED}${launcher}" || die
	dosym "../$(get_libdir)/orca/orca-ide" /usr/bin/orca-ide

	# One pass for every exec-bit restoration. doins strips the bits electron-
	# builder's afterPack hooks set in dist/ (chmodUnixCliLaunchers, the
	# agent-browser chmod, placeAppImageNodeRuntime) and that the native
	# helpers carry (journal-file-lock, orca-terminal-host — built natively in
	# src_compile — and provider-exec, the process supervisor every POSIX
	# provider CLI launches through; with no fallback launcher, a non-
	# executable copy means no agent can start). The two scripts staged from
	# files/ ship non-executable there (the ripgrep shim, the launcher
	# template). The Wayland helper joins only with the flag (the upstream
	# finalize hook would have chmod'd it). fperms is relative to the image
	# root, so include ${mydir}.
	local -a execs=(
		"${mydir}/bin/orca-ide"
		"${mydir}/agent-browser-linux-${arch}"
		"${mydir}/node-runtime/bin/node"
		"${mydir}/bin/journal-file-lock"
		"${mydir}/bin/orca-terminal-host"
		"${mydir}/bin/orca-provider-exec"
		"${mydir}/ripgrep/linux-${arch}/rg"
		"${launcher}"
	)
	use wayland && execs+=( "${mydir}/bin/orca-wayland-clipboard" )
	local myexe
	for myexe in "${execs[@]}"; do
		fperms 0755 "${myexe}" || die
	done

	# bin/orca-ide (the CLI the app's CliInstaller shim execs) resolves the
	# electron runtime by probing the parent of the install dir for an
	# executable named orca-ide/orca/Orca (upstream layout: the renamed
	# electron binary sits beside resources/). Bridge the system electron
	# slot to that probe name so the CLI finds the runtime.
	dosym "electron-${ELECTRON_SLOT}/electron" /usr/$(get_libdir)/orca-ide

	# Icons: keep the legacy pixmaps copy (tools that only search that dir),
	# plus hicolor copies for the icon-theme cache. GTK only looks in
	# directories declared in the theme's index.theme, and
	# x11-themes/hicolor-icon-theme (0.17) stops at 512x512, so the 256 copy
	# is what actually resolves for menus and notification daemons like
	# xfce4-notifyd; the 1024 one is for systems with a newer index.theme.
	# The desktop entry must reference the icon by absolute path: a themed
	# name "orca-ide" is looked up with context-shortening fallbacks
	# (orca-ide -> orca), and themes like Faenza ship an "orca" icon (the
	# screen reader), which wins over hicolor for menus and notifications.
	newicon resources/build/icon.png orca-ide.png
	newicon -s 256 resources/icon.png orca-ide.png
	newicon -s 1024 resources/build/icon.png orca-ide.png
	make_desktop_entry "/usr/bin/orca-ide %U" Orca \
		"/usr/share/pixmaps/orca-ide.png" "Development" \
		"StartupWMClass=orca"
}

pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

pkg_postinst() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}
