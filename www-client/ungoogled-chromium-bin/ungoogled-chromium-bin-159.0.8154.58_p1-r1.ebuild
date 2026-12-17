# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CHROMIUM_LANGS="af am ar as az be bg bn bs ca cs cy da de el en-GB es es-419 et eu fa fi fil
	fr fr-CA gl gu he hi hr hu hy id is it ja ka kk km kn ko ky lo lt lv mk ml mn mr ms my
	nb ne nl or pa pl pt-BR pt-PT ro ru si sk sl sq sr sr-Latn sv sw ta te th tr uk ur uz
	vi zh-CN zh-HK zh-TW zu"

inherit chromium-2 desktop xdg

DESCRIPTION="Modifications to Chromium for removing Google integration and enhancing privacy"
HOMEPAGE="https://www.chromium.org/Home https://github.com/ungoogled-software/ungoogled-chromium"
DL_URL="https://github.com/PF4Public/gentoo-overlay/releases/download/ungoogled-chromium/${PVR}"
SRC_URI="
	amd64? ( ${DL_URL}/x86-64-debug.tar.bz2 -> ${PF}-x86-64-debug.tar.bz2 )"
	# x86? ( ${DL_URL}/i686.tar.bz2 -> ${PF}-i686.tar.bz2 )"

S="${WORKDIR}"

LICENSE="BSD"
SLOT="0"
KEYWORDS="~amd64"
IUSE="convert-dict enable-driver widevine"

RESTRICT="mirror strip"
REQUIRED_USE="
	x86? ( !widevine )"

RDEPEND="
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXcursor
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	>=x11-libs/libXi-1.6.0
	x11-libs/libXrandr
	x11-libs/libXrender
	x11-libs/libXtst
	x11-libs/libxcb
	media-libs/libva
	media-libs/mesa:=[gbm(+)]
	>=net-print/cups-1.3.11
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/libxml2:2/16
	dev-libs/nspr
	>=dev-libs/nss-3.26
	>=media-libs/alsa-lib-1.0.19
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libjpeg-turbo
	media-libs/libpng
	sys-apps/dbus
	sys-apps/pciutils
	virtual/udev
	x11-libs/cairo
	x11-libs/pango
	media-libs/flac
	>=media-libs/libwebp-0.4.0
	sys-libs/zlib:=[minizip]
	>=media-libs/libavif-1.2.0
	app-accessibility/at-spi2-core
	x11-libs/gtk+:3[X]
	media-libs/lcms
	dev-libs/libxslt
	>=www-client/chromium-common-2
	x11-misc/xdg-utils
	virtual/opengl
	virtual/ttf-fonts"

QA_PREBUILT="*"
CHROMIUM_HOME="/opt/chromium-browser"

pkg_pretend() {
	if ! use widevine; then
		ewarn
		ewarn "widevine was enabled in this build"
		ewarn "If you think this is a mistake let me know in #193"
		ewarn
	fi
}

src_install() {
	# the source package installs into usr/$(get_libdir)/ungoogled-chromium-browser,
	# gaining a -beta suffix when built with a non-stable SLOT
	local browser
	for browser in ungoogled-chromium-browser-beta ungoogled-chromium-browser; do
		[[ -d "usr/$(get_libdir)/${browser}" ]] && break
	done
	[[ -d "usr/$(get_libdir)/${browser}" ]] || die "cannot find the ungoogled-chromium-browser directory in the tarball"

	exeinto "${CHROMIUM_HOME}"
	doexe ./usr/$(get_libdir)/${browser}/chrome
	#* https://github.com/ungoogled-software/ungoogled-chromium/pull/3563
	doexe ./usr/$(get_libdir)/${browser}/chrome_crashpad_handler

	if use convert-dict; then
		newexe "./usr/$(get_libdir)/${browser}/update-dicts.sh" update-dicts.sh
		doexe ./usr/$(get_libdir)/${browser}/convert_dict
	fi

	# chromedriver ships inside the release tarball (the release builds with
	# enable-driver). No /usr/bin symlink on purpose: www-client/ungoogled-
	# chromium owns /usr/bin/ungoogled-chromedriver when built with
	# enable-driver, and a symlink from both packages would collide.
	if use enable-driver; then
		exeinto "${CHROMIUM_HOME}"
		doexe "./usr/$(get_libdir)/${browser}/chromedriver"
	fi

	# The launcher script must export the correct desktop file name
	# as env var CHROME_DESKTOP so XDG can associate it with the app
	local DESKTOP_FILE_NAME="chromium-browser-bin-${PN}.desktop"
	local LAUNCHER_FILE_NAME="./usr/$(get_libdir)/${browser}/chromium-launcher.sh"
	sed -E "s/(^export CHROME_DESKTOP=)\".*\"/\\1\"${DESKTOP_FILE_NAME}\"/" -i "${LAUNCHER_FILE_NAME}" || die
	doexe "${LAUNCHER_FILE_NAME}"

	# It is important that we name the target "chromium-browser",
	# xdg-utils expect it; bug #355517.
	dosym "${CHROMIUM_HOME}/chromium-launcher.sh" /usr/bin/chromium-browser-bin
	# keep the old symlink around for consistency
	dosym "${CHROMIUM_HOME}/chromium-launcher.sh" /usr/bin/chromium-bin

	#TODO where is default?
	# if ! has_version "www-client/ungoogled-chromium" && ! has_version "www-client/chromium"; then
	# 	# Allow users to override command-line options, bug #357629.
	# 	insinto /etc/chromium
	# 	doins ./etc/chromium/default
	# fi

	pushd ./usr/$(get_libdir)/${browser}/locales > /dev/null || die
	chromium_remove_language_paks
	popd

	insinto "${CHROMIUM_HOME}"
	doins ./usr/$(get_libdir)/${browser}/*.bin
	doins ./usr/$(get_libdir)/${browser}/*.pak
	if [[ -d "./usr/$(get_libdir)/${browser}/hyphen-data" ]]; then
		doins -r "./usr/$(get_libdir)/${browser}/hyphen-data"
	fi
	doins ./usr/$(get_libdir)/${browser}/*.so
	doins ./usr/$(get_libdir)/${browser}/icudtl.dat

	doins -r ./usr/$(get_libdir)/${browser}/locales

	# Install vk_swiftshader_icd.json; bug #827861
	doins ./usr/$(get_libdir)/${browser}/vk_swiftshader_icd.json

	if [[ -d out/Release/swiftshader ]]; then
		insinto "${CHROMIUM_HOME}/swiftshader"
		doins ./usr/$(get_libdir)/${browser}/swiftshader/*.so
		insinto "${CHROMIUM_HOME}"
	fi

	use widevine && dosym "../../usr/$(get_libdir)/${browser}/WidevineCdm" "${CHROMIUM_HOME}/WidevineCdm"

	# Install icons
	local branding size
	for size in 16 24 32 48 64 128 256 ; do
		newicon -s ${size} "./usr/share/icons/hicolor/${size}x${size}/apps/${browser}.png" \
			chromium-browser-bin.png
	done

	local desktop_entry_name="Chromium"
	if has_version "www-client/ungoogled-chromium" || has_version "www-client/chromium"; then
		# Differentiate if others installed
		desktop_entry_name="Ungoogled"
	fi

	local mime_types="text/html;text/xml;application/xhtml+xml;"
	mime_types+="x-scheme-handler/http;x-scheme-handler/https;" # bug #360797
	mime_types+="x-scheme-handler/ftp;" # bug #412185
	mime_types+="x-scheme-handler/mailto;x-scheme-handler/webcal;" # bug #416393
	make_desktop_entry \
		chromium-browser-bin \
		"${desktop_entry_name}" \
		chromium-browser-bin \
		"Network;WebBrowser" \
		"MimeType=${mime_types}\nStartupWMClass=chromium-browser-bin"
	sed -e "/^Exec/s/$/ %U/" -i "${ED}"/usr/share/applications/*.desktop || die

	# Install GNOME default application entry (bug #303100).
	insinto /usr/share/gnome-control-center/default-apps
	sed -i '/chromium-browser/{s++chromium-browser-bin+;h};${x;/./{x;q0};x;q1}' \
			./usr/share/gnome-control-center/default-apps/${browser}.xml || die
	newins ./usr/share/gnome-control-center/default-apps/${browser}.xml chromium-browser-bin.xml
}

pkg_postinst() {
	elog "VA-API is disabled by default at runtime. You have to enable it"
	elog "by adding --enable-features=VaapiVideoDecoder and "
	elog "--disable-features=UseChromeOSDirectVideoDecoder to CHROMIUM_FLAGS"
	elog "in /etc/chromium/default."

	if use widevine; then
		elog "widevine requires binary plugins, which are distributed separately"
		elog "Make sure you have www-plugins/chrome-binary-plugins installed"
	fi

	if use enable-driver; then
		elog "chromedriver is installed to ${CHROMIUM_HOME}/chromedriver (no"
		elog "/usr/bin symlink - www-client/ungoogled-chromium owns that name)"
	fi
}
