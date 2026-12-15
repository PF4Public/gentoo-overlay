# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=no
DISTUTILS_SINGLE_IMPL=1
PYTHON_COMPAT=( python3_{12..15} )

inherit distutils-r1 systemd

if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/FlareSolverr/FlareSolverr.git"
	SRC_URI=""
else
	SRC_URI="https://github.com/FlareSolverr/FlareSolverr/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	KEYWORDS="~amd64 ~arm64"
	S="${WORKDIR}/FlareSolverr-${PV}"
fi

DESCRIPTION="Proxy server to bypass Cloudflare protection"
HOMEPAGE="https://github.com/FlareSolverr/FlareSolverr"
LICENSE="MIT"
SLOT="0"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RESTRICT="test"

PATCHES=(
	# use the system ungoogled-chromium browser and chromedriver instead of
	# downloading a matching chromedriver at runtime
	"${FILESDIR}/use-system-chromedriver.patch"
)

RDEPEND="
	acct-group/flaresolverr
	acct-user/flaresolverr

	|| (
		www-client/ungoogled-chromium-bin[enable-driver]
		www-client/ungoogled-chromium[enable-driver]
	)

	x11-base/xorg-server[xvfb]

	$(python_gen_cond_dep '
		dev-python/bottle[${PYTHON_USEDEP}]
		dev-python/certifi[${PYTHON_USEDEP}]
		dev-python/func-timeout[${PYTHON_USEDEP}]
		dev-python/packaging[${PYTHON_USEDEP}]
		dev-python/prometheus-client[${PYTHON_USEDEP}]
		dev-python/requests[${PYTHON_USEDEP}]
		dev-python/selenium[${PYTHON_USEDEP}]
		dev-python/waitress[${PYTHON_USEDEP}]
		dev-python/websockets[${PYTHON_USEDEP}]
		dev-python/xvfbwrapper[${PYTHON_USEDEP}]
	')
"

python_install() {
	# the app runs from source: give the entry point a shebang, make it
	# executable and link it into PATH
	sed -i -e "1i#!${EPREFIX}/usr/bin/${EPYTHON}" "src/flaresolverr.py" || die

	python_moduleinto flaresolverr
	python_domodule src/* package.json

	local entry="$(python_get_sitedir)/${PN}/flaresolverr.py"
	fperms +x "${entry}"
	dosym -r "${entry}" "${EPREFIX}/usr/bin/${PN}"

	systemd_newunit "${FILESDIR}/flaresolverr.service" "${PN}.service"
	newinitd "${FILESDIR}/flaresolverr.init" "${PN}"
}
