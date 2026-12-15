# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=setuptools
PYTHON_COMPAT=( python3_{12..15} )

inherit distutils-r1

if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/kata198/func_timeout.git"
	SRC_URI=""
else
	KEYWORDS="~amd64 ~arm64"
	SRC_URI="https://github.com/kata198/func_timeout/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/func_timeout-${PV}"
fi

DESCRIPTION="Python module which allows you to specify timeouts for any function"
HOMEPAGE="https://github.com/kata198/func_timeout"
LICENSE="LGPL-3"
SLOT="0"

RESTRICT="test"

DOCS=( README.rst LICENSE )

src_prepare() {
	# py2_raise.py is dead code with Python 2 syntax invalid under py3;
	# guarded so a future upstream removal does not break the live build.
	if [[ -f func_timeout/py2_raise.py ]]; then
		rm func_timeout/py2_raise.py || die
	fi

	distutils-r1_src_prepare
}
