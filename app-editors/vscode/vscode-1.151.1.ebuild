# Copyright 2009-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{11..15} )
ELECTRON_COMPAT=( {43,44,45} )
ELECTRON_SLOT_DEFAULT="43"

inherit desktop electron-r1 flag-o-matic multilib ninja-utils pax-utils portability python-any-r1 toolchain-funcs xdg-utils

DESCRIPTION="Visual Studio Code - Open Source"
HOMEPAGE="https://github.com/microsoft/vscode"
LICENSE="MIT"
SLOT="0"
VS_RIPGREP_V="1.15.9"
SRC_URI="
	https://registry.yarnpkg.com/@vscode/ripgrep/-/ripgrep-${VS_RIPGREP_V}.tgz -> @vscode-ripgrep-${VS_RIPGREP_V}.tgz
"

REPO="https://github.com/microsoft/vscode"
#CODE_COMMIT_ID="ae245c9b1f06e79cec4829f8cd1555206b0ec8f2"
IUSE="api-proposals badge-providers copilot openvsx reh reh-web substitute-urls temp-fix"

if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="${REPO}.git"
	DOWNLOAD=""
	IUSE+=" +build-online"
else
	IUSE+=" +build-online"
	KEYWORDS="amd64 ~arm64 ~ppc64 ~x86"
	DOWNLOAD="${REPO}/archive/"
	if [ -z "$CODE_COMMIT_ID" ]; then
		DOWNLOAD+="${PV}.tar.gz -> ${P}.tar.gz"
	else
		DOWNLOAD+="${CODE_COMMIT_ID}.tar.gz -> ${PN}-${CODE_COMMIT_ID}.tar.gz"
		S="${WORKDIR}/${PN}-${CODE_COMMIT_ID}"
	fi
fi

SRC_URI+="${DOWNLOAD}"

RESTRICT="mirror build-online? ( network-sandbox )"


COMMON_DEPEND="
	>=app-crypt/libsecret-0.18.8:=
	>=x11-libs/libX11-1.6.9:=
	>=x11-libs/libxkbfile-1.1.0:=
	virtual/krb5
	sys-apps/ripgrep
"

#TODO: oniguruma?

RDEPEND="
	${COMMON_DEPEND}
	$(electron_gen_dep)
"

DEPEND="${COMMON_DEPEND}
"

BDEPEND="
	${PYTHON_DEPS}
	$(electron_gen_dep)
	$(python_gen_any_dep '
		dev-python/setuptools[${PYTHON_USEDEP}]
	')
	>=net-libs/nodejs-7.6.0[npm]
"

python_check_deps() {
		python_has_version "dev-python/setuptools[${PYTHON_USEDEP}]"
}

pkg_pretend() {
	einfo
	einfo "Should the build fail with JS/heap OOM errors"
	einfo "try increasing vm.max_map_count"
	einfo

	if ! use build-online; then
		ewarn
		ewarn "Offline build is not implemented yet"
		ewarn "Subscribe to #377 to stay informed"
		ewarn
		[[ -z "${NODIE}" ]] && die "The build will fail!"
	fi
}

src_unpack() {
	electron-r1_env_setup
	if [ -z "$CODE_COMMIT_ID" ]; then
		if [ -f "${DISTDIR}/${P}.tar.gz" ]; then
			unpack "${P}".tar.gz || die
		else
			# if use electron-29 || use electron-30; then
			# 	EGIT_BRANCH="electron-29.x.y"
			# fi
			git-r3_src_unpack
		fi
	else
		unpack "${PN}-${CODE_COMMIT_ID}.tar.gz" || die
	fi
}

src_prepare() {
	electron-r1_env_setup
	default

	# einfo "Restoring electron 12 support"
	# patch -Rup1 -i "${DISTDIR}/${PN}-f95b7e935f0edf1b41a2195fbe380078b29ab8f8.patch" || die

	einfo "Add PPC target to package build scripts"
	patch -p1 -i "${FILESDIR}/add-ppc-target.patch" || die

	einfo "Removing telemetry-extractor"
	# sed -i '/ripgrep"/d' package.json || die
	sed -i '/telemetry-extractor"/d' package.json || die
	sed -i '/git-blame-ignore/d' build/npm/postinstall.ts || die

	# einfo "Allowing any nodejs version"
	# sed -i 's/if (majorNodeVersion < 16.*/if (false){/' build/npm/preinstall.ts || die

	# ewarn "Removing extensions/npm, see #203"
	# ewarn "Please poke Microsoft here: https://github.com/microsoft/vscode/issues/181598"
	# rm -r extensions/npm
	# sed -i '/extensions\/npm/d' build/npm/dirs.ts || die

	#TODO: applicationinsights
	# sed -i '/applicationinsights/d' package.json || die
	# sed -i '/buildWebNodePaths/d' build/gulpfile.compile.ts || die

	# sed -i '/"electron"/d' package.json || die
	# sed -i '/vscode-ripgrep/d' remote/package.json || die
	# sed -i '/"playwright"/d' package.json || die
	# sed -i '/test-web"/d' package.json || die

	# sed -i '/"typescript-web-server"/d' extensions/typescript-language-features/package.json || die

	einfo "Editing preinstall.ts"
	sed -i '/installHeaders();/d' build/npm/preinstall.ts || die

	einfo "Editing postinstall.ts"
	#sed -i "s/ || arg === '--frozen-lockfile'/ || arg === '--frozen-lockfile' || arg === '--offline' || arg === '--no-progress'/" build/npm/postinstall.ts || die
	sed -i '/git config pull/d' build/npm/postinstall.ts || die

	einfo "Editing dirs.ts"
	if ! ( use reh || use reh-web ); then
		sed -i '/remote/d' build/npm/dirs.ts || die
	fi
	# sed -i '/test\/automation/d' build/npm/dirs.ts || die
	# sed -i '/test\/integration\/browser/d' build/npm/dirs.ts || die
	# sed -i '/test\/smoke/d' build/npm/dirs.ts || die
	# sed -i '/test\/monaco/d' build/npm/dirs.ts || die
	# sed -i '/vscode-selfhost-test-provider/d' build/npm/dirs.ts || die

	# einfo "Editing build/gulpfile.extensions.js"
	# sed -i '/bundle-marketplace-extensions-build/d' build/gulpfile.extensions.ts || die

	einfo "Editing build/gulpfile.vscode.ts"
	#sed -i 's/ffmpegChromium: true/ffmpegChromium: false/' build/gulpfile.vscode.ts || die
	sed -i '/ffmpegChromium/d' build/gulpfile.vscode.ts || die
	# sed -i 's$// Build$process.noAsar = true;$' build/gulpfile.vscode.ts || die
	sed -i '/.pipe(electron(electronConfig))/d' build/gulpfile.vscode.ts || die
	sed -i '/prepareBuiltInCopilotRipgrepShim(platform,/d' build/gulpfile.vscode.ts || die
	sed -i '/prepareBuiltInCopilotRipgrepShim(platform,/d' build/gulpfile.reh.ts || die

	if ! use copilot; then
		einfo "Disabling the bundled copilot extension"
		# drop the copilot pnpm root (also its chat-lib member) so its deps are not installed
		sed -i "/'extensions\/copilot'/d" build/npm/dirs.ts || die
		# skip the task that packages the copilot extension into the build
		sed -i '/compileCopilotExtensionBuildTask,/d' build/gulpfile.vscode.ts || die
		sed -i '/compileCopilotExtensionBuildTask,/d' build/gulpfile.reh.ts || die
	fi
	# 1.144+ pre-generates the node compile cache by spawning the packaged
	# binary; the package ships without the electron binary (system
	# electron-r1), so disable the task
	sed -i '/if (shouldGenerateNodeCompileCache(platform, arch, product)) {/,+2d' build/gulpfile.vscode.ts || die

	einfo "Editing build/gulpfile.vscode.linux.ts"
	sed -i 's/gulp.task(buildDebTask);$/gulp.task(prepareDebTask);gulp.task(buildDebTask);/' build/gulpfile.vscode.linux.ts || die
	sed -i 's/const sysroot =.*$/const sysroot = false;/' build/gulpfile.vscode.linux.ts || die
	sed -i 's/const dependencies =.*$/const dependencies = [];/' build/gulpfile.vscode.linux.ts || die

	einfo "Editing product.json"
	mv product.json product.json.bak || die
	sed -i '1d' product.json.bak || die

	cat "${FILESDIR}/heading.json" > product.json

	if use openvsx; then
		cat "${FILESDIR}/openvsx.json" >> product.json
	else
		cat "${FILESDIR}/marketplace.json" >> product.json
	fi

	if use badge-providers; then
		cat "${FILESDIR}/badge_prov.json" >> product.json
	fi

	if use api-proposals; then
		cat "${FILESDIR}/api-proposals.json" >> product.json
	fi

	cat product.json.bak >> product.json

	einfo "Disabling telemetry by default"
	perl -0777 -pi -e "s/'default': true,\n\s*'restricted': true,/'default': false,'restricted': true,/m or die" src/vs/platform/telemetry/common/telemetryService.ts || die
	perl -0777 -pi -e "s/'default': TelemetryConfiguration.ON,/'default': TelemetryConfiguration.OFF,/m or die" src/vs/platform/telemetry/common/telemetryService.ts || die
	perl -0777 -pi -e "s/'default': true,\n\s*'tags': \['usesOnlineServices', 'telemetry'\]/'default': false,'tags': ['usesOnlineServices', 'telemetry']/m or die" src/vs/workbench/electron-browser/desktop.contribution.ts || die

	einfo "Disabling automatic updates by default"
	perl -0777 -pi -e "s/enum: \['none', 'manual', 'start', 'default'\],\n\s*default: 'default',/enum: ['none', 'manual', 'start', 'default'], default: 'none',/m or die" src/vs/platform/update/common/update.config.contribution.ts || die

	if use substitute-urls; then
	ebegin "Substituting urls"
		#Taken from VSCodium; also the vscode-cdn.net source-map CDN, which the
		#build rewrites into the shipped node_modules (rewriteSourceMappingURL)
		TELEMETRY_URLS="([^/]+\.data\.microsoft\.com|vscode-cdn\.net)"
		REPLACEMENT="s/$TELEMETRY_URLS/0\.0\.0\.0/g"
		grep -rl --exclude-dir=.git -E $TELEMETRY_URLS . | xargs sed -i -E $REPLACEMENT
	eend $? || die
	fi

	# einfo "Disabling signature verification for extensions"
	# einfo "as it depends on a package from a hidden repository"
	# patch -p1 -i "${FILESDIR}/disable-signature-verification.patch" || die

	# This tarball predates the upstream Electron 45 update (which landed both
	# fixes in main), so slot 44+ builds still need the patches:
	# - electron 44 removed the old main-process clipboard API; r2 migrates
	#   every call site (nativeHostMainService.ts plus the browserView
	#   "Copy Link" handler) to read()/write()/ClipboardItem
	# - 44.11.5+ (the 44-x-y backport of electron/electron#55119, #55825) and
	#   45 route non-network web worker requests through webRequest without a
	#   frame; the vscode-file guard in app.ts then cancels every worker
	#   module load (diff editor, textmate, ...); allow frameless requests,
	#   leaving them to the protocol handler's valid-roots check
	if [[ ${ELECTRON_SLOT} -ge 44 ]]; then
		einfo "Allowing frameless vscode-file requests (web workers)"
		eapply "${FILESDIR}/allow-frameless-vscode-file-requests.patch"
		einfo "Fixing Clipboard API"
		patch -p1 -i "${FILESDIR}/fix-clipboard-api-r2.patch" || die
	else
		einfo "Keeping old clipboard API (electron ${ELECTRON_SLOT})"
	fi

}

src_configure() {
	electron-r1_env_setup

	local myarch="$(tc-arch)"

	if [[ $myarch = amd64 ]]; then
		VSCODE_ARCH="x64"
	elif [[ $myarch = x86 ]]; then
		VSCODE_ARCH="ia32"
	elif [[ $myarch = arm64 ]]; then
		VSCODE_ARCH="arm64"
	elif [[ $myarch = arm ]]; then
		VSCODE_ARCH="armhf"
	elif [[ $myarch = ppc64 ]]; then
		VSCODE_ARCH="ppc64"
	else
		die "Failed to determine target arch, got '$myarch'."
	fi

	# #TODO: should work starting with electron-22
	# if use electron-20 || use electron-21 || use electron-23 || use electron-24; then
	# 	CPPFLAGS="${CPPFLAGS} -std=c++17";
	# 	use build-online || eerror "build-online should be enabled for nan substitution to work" || die;
	# 	sed -i 's$"resolutions": {$"resolutions": {"nan": "^2.17.0",$' package.json || die;
	# fi

	CPPFLAGS="${CPPFLAGS} -std=c++20";

	einfo "Installing node_modules"
	#! vvvvvv mongodb-js/kerberos fixed in main (> 2.1.0)
	export CXXFLAGS="${CXXFLAGS} -DNODE_API_EXPERIMENTAL_NOGC_ENV_OPT_OUT"
	#! ^^^^^^ mongodb-js/kerberos fixed in main (> 2.1.0)
	export VSCODE_SKIP_NODE_VERSION_CHECK=1
	export VSCODE_SKIP_PRELAUNCH=1
	export npm_config_arch=${VSCODE_ARCH}
	local pnpm_ver
	pnpm_ver=$(node -p 'require("./package.json").packageManager.replace("pnpm@","")') || die
	OLD_PATH=$PATH
	PATH="$T/pnpm/node_modules/.bin:$PATH"
	export PATH
	mkdir "$T/pnpm" || die
	pushd "$T/pnpm" > /dev/null || die
		npm init -y || die
		npm install "pnpm@${pnpm_ver}" || die
	popd > /dev/null || die
	einfo "Using node $(node --version) and pnpm $(pnpm --version) ($(command -v pnpm))"
	pnpm install --no-frozen-lockfile || die
	# --ignore-optional
	# --ignore-engines
	# --production=true
	# --no-progress
	# --skip-integrity-check
	# --verbose

	# # Workaround md4 see https://github.com/webpack/webpack/issues/14560
	# find node_modules/webpack/lib -type f -exec sed -i 's|md4|sha512|g' {} \; || die
	# # For webpack >= 5.61.0
	# sed -i 's/case "sha512"/case "md4"/' node_modules/webpack/lib/util/createHash.js || die


	# einfo "Restoring vscode-ripgrep"
	# pushd "node_modules/@vscode" > /dev/null || die
	# 	tar -xf "${DISTDIR}/@vscode-ripgrep-${VS_RIPGREP_V}.tgz"
	# 	mv package ripgrep
	# 	sed -i 's$module.exports.rgPath.*$module.exports.rgPath = "/usr/bin/rg";\n$' ripgrep/lib/index.js || die
	# 	sed -i '/"postinstall"/d' ripgrep/package.json || die
	# popd > /dev/null || die
	# eend $? || die
	# sed -i "s/\"dependencies\": {/\"dependencies\": {\"@vscode\/ripgrep\": \"^${VS_RIPGREP_V}\",/" package.json || die

	#rm extensions/css-language-features/server/test/pathCompletionFixtures/src/data/foo.asar
	#rm -rf extensions/css-language-features/server/test > /dev/null || die
	# rm -rf extensions/copilot > /dev/null || die

	einfo "Editing build/lib/getVersion.js"
	sed -i '/.*\!version.*/{s++if \(false\)\{+;h};${x;/./{x;q0};x;q1}' \
		build/lib/getVersion.ts || die

	einfo "Disabling in-place process.execve in the native tsgo launcher #516"
	# A concurrent in-place execve() of the large Go tsgo binary, done in the
	# node process, intermittently aborts with a silent SIGABRT. The spawn-based
	# fallback (execFileSync) execs in a fresh child and is unaffected.
	sed -i 's|if (process.platform !== "win32" && typeof process.execve === "function") {|if (false) {|' \
		node_modules/@typescript/native/lib/tsc.js || die
	grep -qF 'if (false) {' node_modules/@typescript/native/lib/tsc.js || ewarn "tsgo execve-disable sed did not match"

	# Electron 45.2.3 backports the Chromium ParseFont rewrite which rejects
	# canvas font strings with leading whitespace, but the follow-up fix
	# (ConsumeWhitespace) only landed in 45.3.2 (electron/electron#55616).
	# xterm's webgl addon builds the glyph font as " normal 24px ..." for
	# non-italic glyphs, so on 45.2.3-45.3.1 the canvas silently keeps
	# 10px sans-serif and the terminal renders tiny glyphs
	# (xtermjs/xterm.js#6297). Attach the separator to the italic branch so
	# the string is always valid; only the affected versions are patched.
	if ( has_version -b ">=dev-util/electron-45.2.3:${ELECTRON_SLOT}" \
			&& ! has_version -b ">=dev-util/electron-45.3.2:${ELECTRON_SLOT}" ) \
		|| ( has_version -b ">=dev-util/electron-bin-45.2.3:${ELECTRON_SLOT}" \
			&& ! has_version -b ">=dev-util/electron-bin-45.3.2:${ELECTRON_SLOT}" ); then
		einfo "Fixing xterm webgl canvas font strings (leading space) #6297"
		local xterm_file
		for xterm_file in node_modules/@xterm/addon-webgl/lib/addon-webgl.js \
			node_modules/@xterm/addon-webgl/lib/addon-webgl.mjs; do
			perl -pi -e 's/(\?)"italic":""/$1"italic ":""/g;
			s/(this\._tmpCtx\.font=`\$\{[^}]+\}) (\$\{[^}]+\})/$1$2/;
			s/(\?"italic ":""\}) (\$\{)/$1$2/' "$xterm_file" || die
			grep -qF '?"italic ":""' "$xterm_file" || \
				ewarn "xterm webgl font patch did not match in ${xterm_file}"
		done
	fi

	# einfo "Copying @vscode/vsce-sign"
	# cp -r build/node_modules/@vscode/vsce* node_modules/@vscode/ || die

	#TODO Although this allows the build to continue, it renders vscode unusable
	#TODO Does it really? Investigate later
	# einfo "Fixing l10n-dev"
	# sed -i 's/return await import_web_tree_sitter/return null; await import_web_tree_sitter/' node_modules/@vscode/l10n-dev/dist/main.js || die
}

src_compile() {
	electron-r1_env_setup
	if [ -d ".git" ]; then
	    COMMIT_ID="$(git rev-parse HEAD)"
	else
		if [ -z "$CODE_COMMIT_ID" ]; then
			COMMIT_ID="${PV}"
		else
			COMMIT_ID="${CODE_COMMIT_ID}"
		fi
	fi
	export BUILD_SOURCEVERSION="${COMMIT_ID}"
	PATH="$T/pnpm/node_modules/.bin:$PATH"
	export PATH

	local myarch="$(tc-arch)"

	if [[ $myarch = amd64 ]]; then
		VSCODE_ARCH="x64"
	elif [[ $myarch = x86 ]]; then
		VSCODE_ARCH="ia32"
	elif [[ $myarch = arm64 ]]; then
		VSCODE_ARCH="arm64"
	elif [[ $myarch = arm ]]; then
		VSCODE_ARCH="armhf"
	elif [[ $myarch = ppc64 ]]; then
		VSCODE_ARCH="ppc64"
	else
		die "Failed to determine target arch, got '$myarch'."
	fi

	export NODE_OPTIONS="--max-old-space-size=12192 --heapsnapshot-near-heap-limit=5"
	#? `exploration`, `insider`, `stable`
	export VSCODE_QUALITY="stable"

	#TODO --experimental-strip-types until node>=22.18 stabilised
	if use temp-fix; then
	node node_modules/gulp/bin/gulp.js vscode-linux-${VSCODE_ARCH}-min || die
	else
	# Real nodejs needed (/usr/bin/node). See https://github.com/microsoft/vscode-l10n/issues/104
	/usr/bin/node node_modules/gulp/bin/gulp.js vscode-linux-${VSCODE_ARCH}-min || die
	fi

	#TODO: make reh use the same node at runtime as main vscode
	if use reh; then
		if use temp-fix; then
		node node_modules/gulp/bin/gulp.js vscode-reh-linux-${VSCODE_ARCH}-min || die
		else
		# Real nodejs needed (/usr/bin/node). See https://github.com/microsoft/vscode-l10n/issues/104
		/usr/bin/node node_modules/gulp/bin/gulp.js vscode-reh-linux-${VSCODE_ARCH}-min || die
		fi
	fi
	if use reh-web; then
		if use temp-fix; then
		node node_modules/gulp/bin/gulp.js vscode-reh-web-linux-${VSCODE_ARCH}-min || die
		else
		# Real nodejs needed (/usr/bin/node). See https://github.com/microsoft/vscode-l10n/issues/104
		/usr/bin/node node_modules/gulp/bin/gulp.js vscode-reh-web-linux-${VSCODE_ARCH}-min || die
		fi
	fi

}

src_install() {
	electron-r1_env_setup
	PATH="$T/pnpm/node_modules/.bin:$PATH"
	export PATH

	#TODO --experimental-strip-types until node>=22.18 stabilised
	if use temp-fix; then
	YARN_CACHE_FOLDER="${T}/.yarn-cache" node --experimental-strip-types node_modules/gulp/bin/gulp.js vscode-linux-${VSCODE_ARCH}-prepare-deb || die
	else
	# Real nodejs needed (/usr/bin/node). See https://github.com/microsoft/vscode-l10n/issues/104
	YARN_CACHE_FOLDER="${T}/.yarn-cache" /usr/bin/node --experimental-strip-types node_modules/gulp/bin/gulp.js vscode-linux-${VSCODE_ARCH}-prepare-deb || die
	fi
	local VSCODE_HOME="/usr/$(get_libdir)/vscode"

	exeinto "${VSCODE_HOME}"
	sed -i '/^ELECTRON/,+3d' "${WORKDIR}"/V*/bin/code-oss || die

	awk -i inplace -v text="$(cat ${FILESDIR}/read_flags_file)" '!/^#/ && !p {print text; p=1} 1' "${WORKDIR}"/V*/bin/code-oss
	sed -i "s|@ELECTRON@|code-oss|" "${WORKDIR}"/V*/bin/code-oss

	echo "VSCODE_PATH=\"/usr/$(get_libdir)/vscode\"
	ELECTRON_PATH=\"/usr/$(get_libdir)/electron-${ELECTRON_SLOT}\"
	CLI=\"\${VSCODE_PATH}/out/cli.js\"
	exec /usr/bin/env ELECTRON_RUN_AS_NODE=1 \
	NPM_CONFIG_NODEDIR=\"\${ELECTRON_PATH}/node/\" \
	\"\${ELECTRON_PATH}/electron\" \"\${CLI}\" --app=\"\${VSCODE_PATH}\" \"\${flags[@]}\" \"\$@\"" >> "${WORKDIR}"/V*/bin/code-oss
	doexe "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/bin/code-oss
	dosym "${VSCODE_HOME}/code-oss" /usr/bin/code-oss
	dosym "${VSCODE_HOME}/code-oss" /usr/bin/code

	insinto "${VSCODE_HOME}"
	# doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/resources/app/*
	doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/extensions
	doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/out
	doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/resources
	doins "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/*.json
	doins "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/*.txt
	#TODO why no asar?
	doins "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/node_modules.asar
	doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/node_modules.asar.unpacked
	# doins -r "${WORKDIR}"/VSCode-linux-${VSCODE_ARCH}/node_modules
	fperms +x ${VSCODE_HOME}/out/vs/base/node/cpuUsage.sh
	fperms +x ${VSCODE_HOME}/out/vs/base/node/ps.sh
	fperms +x ${VSCODE_HOME}/out/vs/base/node/terminateProcess.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/git-editor.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/git-editor-empty.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/askpass.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/askpass-empty.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/ssh-askpass.sh
	fperms +x ${VSCODE_HOME}/extensions/git/dist/ssh-askpass-empty.sh
	fperms +x ${VSCODE_HOME}/node_modules.asar.unpacked/@vscode/ripgrep-universal/bin/linux-${VSCODE_ARCH}/rg
	# fperms +x ${VSCODE_HOME}/node_modules.asar.unpacked/node-pty/build/Release/spawn-helper

	if use reh; then
		tar cf vscode-server-linux-x64.tar.gz -C "${WORKDIR}/vscode-reh-linux-x64/" .
		doins vscode-server-linux-x64.tar.gz
	fi
	if use reh-web; then
		tar cf vscode-server-linux-x64-web.tar.gz -C "${WORKDIR}/vscode-reh-web-linux-x64/" .
		doins vscode-server-linux-x64-web.tar.gz
	fi

	pushd .build/linux/deb/*/code-oss-*/usr/share/ > /dev/null || die

	insinto /usr/share/
	sed -i 's$x-scheme-handler/code-oss$x-scheme-handler/code-oss;x-scheme-handler/vscode$' \
		applications/*andler.desktop || die
	sed -i 's$/usr/share/code-oss/code-oss$/usr/bin/code-oss$' applications/*.desktop || die
	doins -r applications bash-completion pixmaps zsh

	insinto /usr/share/metainfo/
	doins appdata/*

	popd > /dev/null || die
}


pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

pkg_postinst() {
	if use api-proposals; then
		ewarn
		ewarn "You have enabled insiders API, be warned:"
		ewarn "this might be against Microsoft licensing terms."
		ewarn
	fi

	# elog
	# elog "Normally vscode ships some builtin extensions, but they are omitted here"
	# elog "Consult product.json for a list if you want to install them manually"
	# elog "ms-vscode.references-view is one of them, for example"
	# elog

	xdg_icon_cache_update
	xdg_desktop_database_update
}
