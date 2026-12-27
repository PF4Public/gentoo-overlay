# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DOTNET_PKG_COMPAT="10.0"
NUGET_APIS=(
	"https://api.nuget.org/v3-flatcontainer"
	"https://pkgs.dev.azure.com/Lidarr/Lidarr/_packaging/Taglib/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/dotnet-bsd-crossbuild/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/Mono.Posix.NETStandard/nuget/v3/flat2"
)
NUGETS="
	autofixture@4.18.1
	bouncycastle.cryptography@2.7.0
	castle.core@5.1.1
	coverlet.collector@10.1.0
	dapper@2.1.89
	diacritical.net@1.0.5
	dryioc.dll@5.4.0
	dryioc.dll@5.4.3
	dryioc.microsoft.dependencyinjection@6.2.0
	dynamitey@3.0.3
	equ@2.3.0
	fare@2.1.1
	fluentassertions@7.2.2
	fluentmigrator@8.0.1
	fluentmigrator.abstractions@8.0.1
	fluentmigrator.extensions.postgres@8.0.1
	fluentmigrator.runner.core@8.0.1
	fluentmigrator.runner.postgres@8.0.1
	fluentmigrator.runner.sqlite@8.0.1
	fluentvalidation@9.5.4
	ical.net@4.3.1
	impromptuinterface@8.1.0
	ipaddressrange@6.3.0
	mailkit@4.18.2
	microsoft.applicationinsights@2.23.0
	microsoft.aspnetcore.cryptography.internal@10.0.15
	microsoft.aspnetcore.cryptography.keyderivation@10.0.15
	microsoft.aspnetcore.http.connections.client@10.0.15
	microsoft.aspnetcore.signalr.client@10.0.15
	microsoft.aspnetcore.signalr.client.core@10.0.15
	microsoft.codecoverage@18.12.0
	microsoft.extensions.configuration@10.0.15
	microsoft.extensions.configuration.abstractions@10.0.15
	microsoft.extensions.configuration.abstractions@8.0.0
	microsoft.extensions.configuration.binder@10.0.15
	microsoft.extensions.configuration.commandline@10.0.15
	microsoft.extensions.configuration.environmentvariables@10.0.15
	microsoft.extensions.configuration.fileextensions@10.0.15
	microsoft.extensions.configuration.json@10.0.15
	microsoft.extensions.configuration.usersecrets@10.0.15
	microsoft.extensions.dependencyinjection@10.0.15
	microsoft.extensions.dependencyinjection@8.0.0
	microsoft.extensions.dependencyinjection.abstractions@10.0.15
	microsoft.extensions.dependencyinjection.abstractions@7.0.0
	microsoft.extensions.dependencymodel@8.0.2
	microsoft.extensions.diagnostics@10.0.15
	microsoft.extensions.diagnostics.abstractions@10.0.15
	microsoft.extensions.fileproviders.abstractions@10.0.15
	microsoft.extensions.fileproviders.physical@10.0.15
	microsoft.extensions.filesystemglobbing@10.0.15
	microsoft.extensions.hosting@10.0.15
	microsoft.extensions.hosting.abstractions@10.0.15
	microsoft.extensions.hosting.windowsservices@10.0.15
	microsoft.extensions.logging@10.0.15
	microsoft.extensions.logging@8.0.0
	microsoft.extensions.logging.abstractions@10.0.0
	microsoft.extensions.logging.abstractions@10.0.15
	microsoft.extensions.logging.configuration@10.0.15
	microsoft.extensions.logging.console@10.0.15
	microsoft.extensions.logging.debug@10.0.15
	microsoft.extensions.logging.eventlog@10.0.15
	microsoft.extensions.logging.eventsource@10.0.15
	microsoft.extensions.options@10.0.15
	microsoft.extensions.options@8.0.0
	microsoft.extensions.options.configurationextensions@10.0.15
	microsoft.extensions.primitives@10.0.15
	microsoft.netcore.platforms@1.1.0
	microsoft.net.test.sdk@18.12.0
	microsoft.openapi@2.7.5
	microsoft.testing.extensions.telemetry@2.4.1
	microsoft.testing.extensions.trxreport.abstractions@2.4.1
	microsoft.testing.extensions.vstestbridge@2.4.1
	microsoft.testing.platform@2.4.1
	microsoft.testing.platform.msbuild@2.4.1
	microsoft.testplatform.adapterutilities@18.10.1
	microsoft.testplatform.objectmodel@18.12.0
	microsoft.testplatform.objectmodel@18.9.0
	microsoft.testplatform.testhost@18.12.0
	microsoft.win32.systemevents@6.0.0
	mimekit@4.18.2
	mono.nat@3.0.0
	monotorrent@3.0.2
	moq@4.18.4
	nbuilder@6.1.0
	netstandard.library@1.6.1
	newtonsoft.json@10.0.3
	newtonsoft.json@12.0.3
	newtonsoft.json@13.0.4
	nlog@5.0.0
	nlog@5.2.5
	nlog@5.5.0
	nlog@5.5.1
	nlog.extensions.logging@5.5.0
	nlog.layouts.clefjsonlayout@1.0.5
	nlog.targets.syslog@7.0.0
	nodatime@3.2.0
	npgsql@10.0.3
	nunit3testadapter@6.3.1
	nunit@4.6.1
	nunitxml.testlogger@8.1.0
	openur.chromaprintstatic@1.6.2.10
	openur.mono.unix@7.1.0.256
	openur.taglibsharp@2.5.0.10
	polly@8.9.1
	polly.contrib.waitandretry@1.1.1
	polly.core@8.9.1
	restsharp@106.15.0
	restsharp.serializers.systemtextjson@106.15.0
	reusabletasks@4.0.0
	selenium.support@3.141.0
	selenium.webdriver@3.141.0
	selenium.webdriver.chromedriver@134.0.6998.16500
	sentry@5.16.3
	sharpziplib@1.4.2
	sixlabors.imagesharp@3.1.12
	sourcegear.sqlite3@3.53.4
	spotifyapi.web@5.1.1
	stylecop.analyzers.unstable@1.2.0.556
	swashbuckle.aspnetcore.annotations@10.3.1
	swashbuckle.aspnetcore.swagger@10.3.1
	swashbuckle.aspnetcore.swaggergen@10.3.1
	system.componentmodel.annotations@5.0.0
	system.configuration.configurationmanager@6.0.0
	system.data.sqlite@2.0.4
	system.diagnostics.eventlog@10.0.15
	system.diagnostics.eventlog@6.0.0
	system.drawing.common@6.0.0
	system.io.abstractions@17.0.24
	system.io.abstractions.testinghelpers@17.0.24
	system.io.filesystem.accesscontrol@5.0.0
	system.security.cryptography.pkcs@10.0.13
	system.security.cryptography.pkcs@10.0.15
	system.security.cryptography.protecteddata@6.0.0
	system.security.permissions@6.0.0
	system.serviceprocess.servicecontroller@10.0.15
	system.valuetuple@4.6.1
	system.valuetuple@4.6.2
	system.windows.extensions@6.0.0
"

inherit dotnet-pkg systemd
if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/Lidarr/Lidarr.git"
	EGIT_BRANCH="develop"
	S="${WORKDIR}/${P}"
	GITHUB_SRC=""
	DEPS_SRC=""
else
	KEYWORDS="~amd64"
	S="${WORKDIR}/Lidarr-${PV}"
	GITHUB_SRC="
	https://github.com/Lidarr/Lidarr/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	DEPS_SRC="
	https://github.com/PF4Public/gentoo-overlay/releases/download/${PN}/${PV}/${P}-deps.tar.xz"
fi

DESCRIPTION="Lidarr is a music collection manager for usenet and bit-torrent users"
HOMEPAGE="https://lidarr.video"
SRC_URI="${GITHUB_SRC}
	${DEPS_SRC}
	${NUGET_URIS}
"

LICENSE="GPL-3+"
SLOT="0"
# build-online: the live ebuild installs the UI deps at build time (yarn
# install); the released ebuilds are offline (prebuilt node_modules distfile)
IUSE="+build-online"
RESTRICT="test build-online? ( network-sandbox )"

DOTNET_PKG_PROJECTS=( "src/Lidarr.sln" )
DOTNET_PKG_BAD_PROJECTS=(
	"src/NzbDrone.Api.Test/Lidarr.Api.Test.csproj"
	"src/NzbDrone.Automation.Test/Lidarr.Automation.Test.csproj"
	"src/NzbDrone.Common.Test/Lidarr.Common.Test.csproj"
	"src/NzbDrone.Core.Test/Lidarr.Core.Test.csproj"
	"src/NzbDrone.Host.Test/Lidarr.Host.Test.csproj"
	"src/NzbDrone.Integration.Test/Lidarr.Integration.Test.csproj"
	"src/NzbDrone.Libraries.Test/Lidarr.Libraries.Test.csproj"
	"src/NzbDrone.Mono.Test/Lidarr.Mono.Test.csproj"
	"src/NzbDrone.Test.Common/Lidarr.Test.Common.csproj"
	"src/NzbDrone.Test.Dummy/Lidarr.Test.Dummy.csproj"
	"src/NzbDrone.Update.Test/Lidarr.Update.Test.csproj"
	"src/NzbDrone.Windows.Test/Lidarr.Windows.Test.csproj"
	"src/NzbDrone.Windows/Lidarr.Windows.csproj"
	"src/ServiceHelpers/ServiceInstall/ServiceInstall.csproj"
	"src/ServiceHelpers/ServiceUninstall/ServiceUninstall.csproj"
)

RDEPEND="
	acct-group/lidarr
	acct-user/lidarr
	dev-db/sqlite
	media-video/mediainfo
"
BDEPEND="
	sys-apps/yarn
"

PATCHES=(
	"${FILESDIR}/look-up-package_info-in-the-startup-folder.patch"
)

pkg_setup() {
	dotnet-pkg_pkg_setup

	export DOTNET_PKG_BUILD_EXTRA_ARGS=(
		-p:"AssemblyConfiguration=develop"
		-p:"AssemblyVersion=${PV}"
		-p:"RuntimeIdentifiers=${DOTNET_PKG_RUNTIME}"
		-p:"SentryUploadSymbols=false"
		-t:"PublishAllRids"
	)

	# don't emit PDBs, they would just be installed; EmbedAllSources
	# (set in the source tree) needs a PDB to embed sources into
	if ! use debug ; then
		DOTNET_PKG_BUILD_EXTRA_ARGS+=(
			-p:"DebugType=none"
			-p:"EmbedAllSources=false"
		)
	fi
}

src_unpack() {
	if [[ ${PV} = *9999* ]]; then
		git-r3_src_unpack
		# populate the local nuget feed the offline restore reads from
		dotnet-pkg_src_unpack
		# the live tree's UI deps, installed at build time (build-online);
		# the released ebuilds unpack the prebuilt node_modules distfile
		# yarn's global-bin-folder probe mkdirs /usr/local/bin on every invocation;
		# the sandbox denies it where the directory is missing, so PREFIX redirects (#557)
		( cd "${S}" && PREFIX="${T}" yarn install --frozen-lockfile ) || die
	else
		# dotnet-pkg_src_unpack unpacks the source and the
		# ${P}-deps.tar.xz distfile (the prebuilt UI node_modules)
		dotnet-pkg_src_unpack
	fi
}

src_prepare() {
	dotnet-pkg_src_prepare
	dotnet-pkg_remove-bad "${DOTNET_PKG_PROJECTS[0]}"
}

src_compile() {
	dotnet-pkg_src_compile

	# yarn's global-bin-folder probe mkdirs /usr/local/bin on every invocation;
	# the sandbox denies it where the directory is missing, so PREFIX redirects (#557)
	PREFIX="${T}" yarn run build --env production --no-stats || die
	cp -r "${S}/_output/UI" "${DOTNET_PKG_OUTPUT}" || die
}

src_install() {
	dotnet-pkg_src_install

	# drop the UI sourcemaps
	find "${ED}/usr/share/${P}" -name "*.map" -delete

	# This disables the built-in update feature
	insinto "/usr/share/${P}"
	echo "PackageVersion=${PV}" | cat "${FILESDIR}/package_info" - > package_info
	doins package_info

	systemd_newunit "${FILESDIR}/lidarr.service" "lidarr.service"
	newinitd "${FILESDIR}/lidarr.init" "lidarr"
}
