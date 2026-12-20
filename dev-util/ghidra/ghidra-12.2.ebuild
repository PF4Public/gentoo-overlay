# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

# application.python.supported
PYTHON_COMPAT=( python3_{9..15} )

inherit desktop edo java-pkg-2 multiprocessing python-any-r1 xdg

if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/NationalSecurityAgency/ghidra.git"
	EGIT_BRANCH="master"
else
	SRC_URI="https://github.com/NationalSecurityAgency/ghidra/archive/refs/tags/Ghidra_${PV}_build.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/ghidra-Ghidra_${PV}_build"
	KEYWORDS="amd64"
fi

DESCRIPTION="Ghidra is a software reverse engineering (SRE) framework"
HOMEPAGE="https://github.com/NationalSecurityAgency/ghidra"

LICENSE="Apache-2.0"
LICENSE+=" Apache-2.0-with-LLVM-exceptions BSD CC-BY-2.5 EPL-2.0"
LICENSE+=" GPL-2-with-classpath-exception LGPL-2.1 LGPL-3+ MIT MPL-2.0"
LICENSE+=" POSTGRESQL PSF-2 public-domain ZLIB"
SLOT="0"
IUSE="+build-online"
RESTRICT="test build-online? ( network-sandbox )"

# Requires JDK 25+ (application.java.min), Gradle 9.1+, and a Python with pip
# for the PyGhidra type-stub wheel (the build shells out to `python3 -m pip`).
DEPEND=">=virtual/jdk-25:*"
RDEPEND=">=virtual/jre-25"
BDEPEND="
	${PYTHON_DEPS}
	dev-python/pip
	>=dev-java/gradle-bin-9.1
	dev-java/java-config
"

DOCS=( CONTRIBUTING.md DevGuide.md DISCLAIMER.md NOTICE README.md SECURITY.md )

# sun.awt.AppContext was removed in JDK 27; the 12.2 tag still uses it in two
# main-source test-support classes. Upstream removed those uses after the tag
# (GP-7498, commit 8f85b1059d79) — this backports that two-file subset so the
# tree also compiles against newer JDKs. The 9999 tracks master, which already
# carries the upstream fix, so it needs no patch.
PATCHES=( "${FILESDIR}/remove-sun-awt-appcontext-uses.patch" )

# both java-pkg-2 and python-any-r1 EXPORT_FUNCTIONS pkg_setup and the
# inherit line puts python-any-r1 last, so its pkg_setup would replace the
# java one — call both explicitly (java-pkg_init selects the JDK from DEPEND
# and exports JAVA_HOME for gradle)
pkg_setup() {
	java-pkg-2_pkg_setup
	python-any-r1_pkg_setup
	# Gradle must be able to RUN on the JVM java-pkg_init selected: JVM 27
	# needs gradle >= 9.8 (older Gradle dies with "Unsupported class file
	# major version 71"); the >= 9.1 BDEPEND floor only covers JVM <= 26,
	# and dep syntax cannot condition a floor on another package's resolved
	# slot, so enforce the pairing here instead of failing mid-compile.
	local jvm_major gver gm gn
	jvm_major=$("${JAVA_HOME}"/bin/java -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\).*/\1/p' | head -n 1)
	if (( ${jvm_major:-0} >= 27 )); then
		gver=$(gradle --version 2>/dev/null | sed -n 's/^Gradle \([0-9][0-9]*\.[0-9][0-9]*\).*/\1/p' | head -n 1)
		if [[ -z ${gver} ]]; then
			die "gradle --version failed on JVM ${jvm_major}; gradle >= 9.8 is required to run on it"
		fi
		gm=${gver%%.*}
		gn=${gver#*.}
		gn=${gn%%.*}
		if (( gm < 9 || ( gm == 9 && gn < 8 ) )); then
			die "gradle ${gver} cannot run on JVM ${jvm_major}; gradle >= 9.8 is required"
		fi
	fi
}

# call the eclass function directly, not `default`: default would run the
# EAPI 8 src_prepare default, which applies PATCHES itself, and the explicit
# eapply below would then fail applying the patch a second time
src_prepare() {
	java-pkg-2_src_prepare
	eapply "${PATCHES[@]}"
}

src_compile() {
	local -x HOME="${T}/home"
	# some JVMs take user.home from the passwd database instead of $HOME:
	# pin it for the gradle client and the forked JVMs
	local -x JAVA_TOOL_OPTIONS="-Duser.home=${HOME}"
	mkdir -p "${HOME}" || die

	# Fetch the non-maven dependencies into ${S}/dependencies and create
	# dependencies/flatRepo, which the build requires to resolve them.
	edo gradle \
		--no-daemon \
		--no-watch-fs \
		--gradle-user-home="${T}/gradle" \
		-I gradle/support/fetchDependencies.gradle \
		-DhideDownloadProgress \
		-DnoEclipse

	# Assemble the full distribution for the current platform in build/dist.
	edo gradle \
		--no-daemon \
		--no-watch-fs \
		--gradle-user-home="${T}/gradle" \
		--parallel --max-workers="$(get_makeopts_jobs)" \
		assembleAll
}

src_install() {
	local ver rel
	ver=$(sed -n 's/^application\.version=//p' Ghidra/application.properties)
	rel=$(sed -n 's/^application\.release\.name=//p' Ghidra/application.properties)
	local distdir="build/dist/ghidra_${ver}_${rel}"
	[[ -d ${distdir} ]] || die "distribution directory ${distdir} not found"

	insinto "/opt/${P}"
	doins -r "${distdir}/."

	dosym "../opt/${P}/ghidraRun" "/usr/bin/${PN}"
	dosym "../opt/${P}/support/analyzeHeadless" \
		"/usr/bin/${PN}-analyze-headless"

	# the logo is 1497x1015, too big for a 256x256 hicolor entry: install it
	# as a scalable icon instead
	newicon "${S}/Ghidra/Features/Base/src/main/resources/images/GHIDRA_1.png" "${PN}.png"
	domenu "${FILESDIR}/${PN}.desktop"

	einstalldocs
}

pkg_postinst() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}

pkg_postrm() {
	xdg_icon_cache_update
	xdg_desktop_database_update
}
