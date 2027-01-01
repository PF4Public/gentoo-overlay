# Copyright 2009-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

RUST_MIN_VER="1.99"

inherit cargo desktop multiprocessing shell-completion xdg-utils

DESCRIPTION="The open source AI coding agent"
HOMEPAGE="https://github.com/anomalyco/opencode"
LICENSE="MIT"
SLOT="0"

REPO="https://github.com/anomalyco/opencode"

# Universal ebuild, the 1.x pattern: the same file serves the release (the
# v${PV} tarball) and the live 9999 (the git tree). The 9999 is
# dual-purpose, but the bump automation must never template the 1.x line
# from it (the two lines have different build systems — electron vs the
# Rune desktop), so opencode's templates are the per-major release
# ebuilds (Workers.pm).
if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="${REPO}.git"
	DOWNLOAD=""
else
	KEYWORDS="~amd64 ~arm64"
	DOWNLOAD="${REPO}/archive/"
	DOWNLOAD+="v${PV}.tar.gz -> ${P}.tar.gz"
fi

SRC_URI="${DOWNLOAD}"

# The terminal crate's build.rs extracts the pinned archives it downloads —
# above all the ~470 MB Zig toolchain tree, plus the Ghostty source tarball —
# through tar under a 120 s hang-guard timeout; on I/O-contended machines that
# guard kills the extraction mid-way (the build then dies in the terminal
# crate's build script). Raise it to 15 min — still far short of a real hang.
# Re-derive this patch as an -rN successor if the const line it touches moves
# upstream. The default EAPI-8 src_prepare applies PATCHES (then eapply_user).
PATCHES=( "${FILESDIR}/raise-tar-extract-timeout.patch" )

IUSE="X wayland"

# v2 rewrote the desktop app natively in Rust on the Rune framework
# (packages/desktop — no Electron); the CLI (packages/cli) is still built
# with bun. Both resolve their dependencies from the network at build time
# (the tarball's Cargo.lock / bun.lock pin them; as in dev-util/kuna, the
# cargo eclass's offline directory source is replaced with a minimal online
# config in src_unpack), and the desktop's terminal crate downloads its
# pinned Zig and libghostty-vt archives from build.rs. The bun-compiled CLI
# carries an appended EOF payload that stripping corrupts (upstream's own
# packaging strips only the desktop binary), so strip is off package-wide.
# amd64/arm64 only: the desktop's terminal crate pins Zig and libghostty-vt
# archives for those two hosts, and the bun runtime the CLI embeds ships
# x64/arm64 builds (the 1.x line keeps the wider set).
RESTRICT="mirror network-sandbox strip"

COMMON_DEPEND="
	sys-apps/ripgrep
	dev-db/sqlite
	app-arch/zstd
	dev-libs/openssl
"

# The Rune desktop's runtime stack (GPU, window system, terminal, audio,
# fonts, D-Bus) — mirrors the runtime library set of upstream's nix
# derivation and its .deb Depends. The display servers are runtime
# options (the protocol backends are compiled in unconditionally): X?
# covers the X11 client libraries, wayland? the Wayland client library;
# libxkbcommon serves both.
RDEPEND="
	${COMMON_DEPEND}
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/vulkan-loader
	sys-apps/dbus
	virtual/opengl
	x11-libs/libxkbcommon
	X? (
		x11-libs/libX11
		x11-libs/libXcursor
		x11-libs/libXext
		x11-libs/libXi
		x11-libs/libXrandr
		x11-libs/libxcb
	)
	wayland? (
		dev-libs/wayland
	)
"

DEPEND="${COMMON_DEPEND}"

BDEPEND="
	virtual/pkgconfig
	amd64? ( dev-lang/nasm )
	>=net-libs/nodejs-7.6.0[npm]
"

src_unpack() {
	if [ -f "${DISTDIR}/${P}.tar.gz" ]; then
		cargo_src_unpack
	else
		git-r3_src_unpack
	fi

	# cargo_env requires the eclass's cargo config, which the live path
	# does not get from cargo_src_unpack (and the release path's offline
	# config is replaced anyway). The eclass pins cargo offline against a
	# local directory source, but this package resolves the in-tree
	# Cargo.lock (including the git-sourced Rune crates) against crates.io
	# and GitHub at build time (RESTRICT network-sandbox), so replace the
	# generated config with the minimal online one from files/ (the way
	# dev-util/kuna does), stamping in the parallelism makeopts_jobs asks
	# for.
	cargo_gen_config

	mkdir -p "${ECARGO_HOME}" || die
	sed -e "s/@JOBS@/$(makeopts_jobs)/" \
		"${FILESDIR}/cargo-config.toml" > "${ECARGO_HOME}/config.toml" || die
}

src_configure() {
	cargo_src_configure
}

src_compile() {
	# --- CLI (bun) ---

	# Install the bun version the tree's packageManager field pins (the
	# build scripts refuse to run under any other version), the way the
	# 1.x ebuilds install bun.
	local bun_ver
	bun_ver=$(node -p "require('${S}/package.json').packageManager.split('@')[1]") || die

	einfo "Installing bun ${bun_ver}"
	mkdir -p "${T}/bun" || die
	pushd "${T}/bun" > /dev/null || die
	npm init -y
	npm install "bun@${bun_ver}"
	popd > /dev/null || die
	PATH="${T}/bun/node_modules/.bin:${PATH}"
	export PATH

	einfo "Installing node_modules"
	pushd "${S}" > /dev/null || die
	bun install --frozen-lockfile --ignore-scripts || die
	# The root postinstall that --ignore-scripts skips: make node-pty's
	# spawn-helper executable.
	bun run --cwd packages/core fix-node-pty || die
	popd > /dev/null || die

	pushd "${S}/packages/cli" > /dev/null || die
	if [[ ${PV} != *9999* ]]; then
		local -x OPENCODE_VERSION="${PV}"
		local -x OPENCODE_CHANNEL='prod'
	fi
	einfo "Building CLI"
	bun --bun ./script/build.ts --single --baseline --skip-install --skip-ripgrep --skip-web-ui || die
	popd > /dev/null || die

	# --- desktop (Rust, the Rune framework) ---

	# Baked in at compile time (option_env!): the stable channel selects
	# the production service file and the bundled-CLI search path
	# (<prefix>/share/opencode/opencode-cli) that src_install provides.
	# Thin LTO + 16 codegen units keep one rustc below the ~10 GB the
	# shipping fat-LTO profile wants (upstream's nix derivation does the
	# same).
	local -x OPENCODE_RUNE_VERSION="${PV}"
	local -x OPENCODE_RUNE_BUILD_CHANNEL='stable'
	local -x OPENCODE_RUNE_SERVICE_FILE='service-prod.json'
	local -x CARGO_PROFILE_RELEASE_LTO='thin'
	local -x CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16

	pushd "${S}/packages/desktop" > /dev/null || die
	einfo "Building desktop"
	cargo_src_compile -p opencode-desktop
	popd > /dev/null || die
}

src_install() {
	# --- CLI ---
	local -a cli_bins=( "${S}"/packages/cli/dist/cli-linux-*/bin/opencode )
	[[ ${#cli_bins[@]} -eq 1 && -x ${cli_bins[0]} ]] || die "no single CLI binary under packages/cli/dist"

	exeinto "/usr/$(get_libdir)/opencode"
	doexe "${cli_bins[0]}"
	dosym "../$(get_libdir)/opencode/opencode" /usr/bin/opencode

	# Shell completions: v2 dropped the `completion` subcommand, so the
	# CLI emits them through the global --completions flag (bash, zsh,
	# fish; sh emits the bash script). Run the freshly built binary to
	# generate them.
	local cli="${ED}/usr/$(get_libdir)/opencode/opencode"
	"${cli}" --completions bash > "${T}/opencode.bash" || die
	"${cli}" --completions zsh > "${T}/_opencode" || die
	"${cli}" --completions fish > "${T}/opencode.fish" || die
	newbashcomp "${T}/opencode.bash" opencode
	newzshcomp "${T}/_opencode" _opencode
	newfishcomp "${T}/opencode.fish" opencode.fish

	# --- desktop ---
	dobin "${S}/packages/desktop/target/$(usex debug debug release)/opencode-desktop"

	# The desktop locates its bundled CLI under <prefix>/share (the stable
	# channel's find_bundled_cli path); point it at the CLI above and
	# record the version beside it.
	insinto /usr/share/opencode
	echo "${PV}" > "${T}/opencode-cli.version" || die
	doins "${T}/opencode-cli.version"
	dosym "../../$(get_libdir)/opencode/opencode" /usr/share/opencode/opencode-cli

	# The externalized non-English locales the i18n build step emits for a
	# non-local channel; the desktop resolves them under
	# <prefix>/share/opencode-desktop/i18n.
	local i18n_dir f
	local -a i18n_files=()
	i18n_dir=$(find "${S}/packages/desktop/target" -maxdepth 4 -type d -name i18n 2>/dev/null | head -n 1)
	if [[ -n ${i18n_dir} ]]; then
		for f in "${i18n_dir}"/*.txt "${i18n_dir}"/*.spans; do
			[[ -f ${f} ]] && i18n_files+=( "${f}" )
		done
	fi
	if [[ ${#i18n_files[@]} -gt 0 ]]; then
		insinto /usr/share/opencode-desktop/i18n
		doins "${i18n_files[@]}"
	else
		ewarn "no i18n locale files found under packages/desktop/target"
	fi

	# Icons (the sizes upstream's Linux packaging installs)
	local size
	for size in 16 22 24 32 48 64 128 256; do
		newicon -s "${size}" "${S}/packages/desktop/apps/desktop/assets/icon-prod/linux/${size}.png" \
			ai.opencode.desktop.png
	done
	newicon -s 512 "${S}/packages/desktop/apps/desktop/assets/icon-prod/art-512.png" \
		ai.opencode.desktop.png

	# Desktop entry claiming the app's URL scheme, the way upstream's
	# .deb/.rpm entries do (opencode:// links then reach the app).
	make_desktop_entry "/usr/bin/opencode-desktop %U" OpenCode \
		"ai.opencode.desktop" "Development;" \
		'StartupWMClass=ai.opencode.desktop\nMimeType=x-scheme-handler/opencode;'

	dodoc "${S}/LICENSE" "${S}/packages/desktop/THIRD_PARTY_NOTICES.md"
}

pkg_postinst() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}
