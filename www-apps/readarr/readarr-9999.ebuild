# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DOTNET_PKG_COMPAT="6.0"
NUGET_APIS=(
	"https://api.nuget.org/v3-flatcontainer"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/dotnet-bsd-crossbuild/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/Mono.Posix.NETStandard/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/SQLite/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/coverlet/_packaging/coverlet-nightly/nuget/v3/flat2"
	"https://pkgs.dev.azure.com/Servarr/Servarr/_packaging/FluentMigrator/nuget/v3/flat2"
)
NUGETS="
autofixture@4.17.0
bouncycastle.cryptography@2.4.0
castle.core@4.4.1
coverlet.collector@3.0.4-preview.27.ge7cb7c3b40
coverlet.core@3.0.4-preview.27.ge7cb7c3b40
dapper@2.0.151
diacritical.net@1.0.4
dryioc.dll@5.4.3
dryioc.microsoft.dependencyinjection@6.2.0
dynamitey@2.0.9.136
equ@2.3.0
fare@2.1.1
fluentassertions@5.10.3
fluentvalidation@9.5.4
ical.net@4.3.1
impromptuinterface@7.0.1
ipaddressrange@6.1.0
lazycache@2.4.0
mailkit@4.8.0
microsoft.aspnetcore.connections.abstractions@6.0.35
microsoft.aspnetcore.http.connections.client@6.0.35
microsoft.aspnetcore.http.connections.common@6.0.35
microsoft.aspnetcore.signalr.client@6.0.35
microsoft.aspnetcore.signalr.client.core@6.0.35
microsoft.aspnetcore.signalr.common@6.0.35
microsoft.aspnetcore.signalr.protocols.json@6.0.35
microsoft.bcl.asyncinterfaces@6.0.0
microsoft.bcl.timeprovider@8.0.0
microsoft.build.tasks.git@1.1.1
microsoft.codecoverage@17.10.0
microsoft.csharp@4.0.1
microsoft.csharp@4.3.0
microsoft.csharp@4.4.1
microsoft.csharp@4.5.0
microsoft.data.sqlclient@2.1.7
microsoft.data.sqlclient.sni.runtime@2.1.1
microsoft.dotnet.platformabstractions@2.1.0
microsoft.extensions.caching.abstractions@2.1.0
microsoft.extensions.caching.abstractions@6.0.0
microsoft.extensions.caching.memory@6.0.2
microsoft.extensions.configuration@6.0.0
microsoft.extensions.configuration@6.0.1
microsoft.extensions.configuration.abstractions@2.0.1
microsoft.extensions.configuration.abstractions@6.0.0
microsoft.extensions.configuration.binder@6.0.0
microsoft.extensions.configuration.commandline@6.0.0
microsoft.extensions.configuration.environmentvariables@6.0.1
microsoft.extensions.configuration.fileextensions@6.0.0
microsoft.extensions.configuration.json@6.0.0
microsoft.extensions.configuration.usersecrets@6.0.1
microsoft.extensions.dependencyinjection@2.2.0
microsoft.extensions.dependencyinjection@6.0.0
microsoft.extensions.dependencyinjection@6.0.1
microsoft.extensions.dependencyinjection.abstractions@2.0.0
microsoft.extensions.dependencyinjection.abstractions@2.2.0
microsoft.extensions.dependencyinjection.abstractions@6.0.0
microsoft.extensions.dependencyinjection.abstractions@7.0.0
microsoft.extensions.dependencymodel@2.1.0
microsoft.extensions.features@6.0.35
microsoft.extensions.fileproviders.abstractions@6.0.0
microsoft.extensions.fileproviders.physical@6.0.0
microsoft.extensions.filesystemglobbing@2.0.1
microsoft.extensions.filesystemglobbing@6.0.0
microsoft.extensions.hosting@6.0.1
microsoft.extensions.hosting.abstractions@6.0.0
microsoft.extensions.hosting.windowsservices@6.0.2
microsoft.extensions.logging@6.0.0
microsoft.extensions.logging.abstractions@2.0.1
microsoft.extensions.logging.abstractions@6.0.0
microsoft.extensions.logging.abstractions@6.0.4
microsoft.extensions.logging.configuration@6.0.0
microsoft.extensions.logging.console@6.0.0
microsoft.extensions.logging.debug@6.0.0
microsoft.extensions.logging.eventlog@6.0.0
microsoft.extensions.logging.eventsource@6.0.0
microsoft.extensions.options@2.0.1
microsoft.extensions.options@6.0.0
microsoft.extensions.options.configurationextensions@6.0.0
microsoft.extensions.primitives@2.0.0
microsoft.extensions.primitives@2.1.0
microsoft.extensions.primitives@6.0.0
microsoft.identity.client@4.21.1
microsoft.identitymodel.jsonwebtokens@6.8.0
microsoft.identitymodel.logging@6.8.0
microsoft.identitymodel.protocols@6.8.0
microsoft.identitymodel.protocols.openidconnect@6.8.0
microsoft.identitymodel.tokens@6.8.0
microsoft.netcore.platforms@1.0.1
microsoft.netcore.platforms@1.1.0
microsoft.netcore.platforms@3.1.0
microsoft.netcore.platforms@5.0.0
microsoft.netcore.targets@1.0.1
microsoft.netcore.targets@1.1.0
microsoft.net.test.sdk@17.10.0
microsoft.openapi@1.6.14
microsoft.sourcelink.common@1.1.1
microsoft.sourcelink.github@1.1.1
microsoft.testplatform.objectmodel@16.9.1
microsoft.testplatform.objectmodel@17.10.0
microsoft.testplatform.testhost@17.10.0
microsoft.win32.primitives@4.3.0
microsoft.win32.registry@4.7.0
microsoft.win32.registry@5.0.0
microsoft.win32.systemevents@4.7.0
microsoft.win32.systemevents@6.0.0
mimekit@4.8.0
mono.cecil@0.11.1
mono.nat@3.0.1
mono.posix.netstandard@5.20.1.34-servarr22
monotorrent@2.0.7
moq@4.17.2
nbuilder@6.1.0
netstandard.library@1.6.1
netstandard.library@2.0.0
newtonsoft.json@10.0.3
newtonsoft.json@13.0.1
newtonsoft.json@13.0.3
newtonsoft.json@9.0.1
nlog@5.1.4
nlog.extensions.logging@5.2.3
nlog.targets.syslog@7.0.0
nodatime@3.2.0
npgsql@7.0.10
nuget.frameworks@5.0.0
nunit@3.14.0
nunit3testadapter@4.2.1
nunitxml.testlogger@3.0.117
pdfsharpcore@1.3.65
polly@8.5.2
polly.contrib.waitandretry@1.1.1
polly.core@8.5.2
restsharp@106.15.0
restsharp.serializers.systemtextjson@106.15.0
reusabletasks@2.0.0
runtime.any.system.collections@4.3.0
runtime.any.system.diagnostics.tools@4.3.0
runtime.any.system.diagnostics.tracing@4.3.0
runtime.any.system.globalization@4.3.0
runtime.any.system.globalization.calendars@4.3.0
runtime.any.system.io@4.3.0
runtime.any.system.reflection@4.3.0
runtime.any.system.reflection.extensions@4.3.0
runtime.any.system.reflection.primitives@4.3.0
runtime.any.system.resources.resourcemanager@4.3.0
runtime.any.system.runtime@4.3.0
runtime.any.system.runtime.handles@4.3.0
runtime.any.system.runtime.interopservices@4.3.0
runtime.any.system.text.encoding@4.3.0
runtime.any.system.text.encoding.extensions@4.3.0
runtime.any.system.threading.tasks@4.3.0
runtime.any.system.threading.timer@4.3.0
runtime.debian.8-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.fedora.23-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.fedora.24-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.native.system@4.0.0
runtime.native.system@4.3.0
runtime.native.system.io.compression@4.3.0
runtime.native.system.net.http@4.3.0
runtime.native.system.security.cryptography.apple@4.3.0
runtime.native.system.security.cryptography.openssl@4.3.0
runtime.opensuse.13.2-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.opensuse.42.1-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.osx.10.10-x64.runtime.native.system.security.cryptography.apple@4.3.0
runtime.osx.10.10-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.rhel.7-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.ubuntu.14.04-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.ubuntu.16.04-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.ubuntu.16.10-x64.runtime.native.system.security.cryptography.openssl@4.3.0
runtime.unix.microsoft.win32.primitives@4.3.0
runtime.unix.system.console@4.3.0
runtime.unix.system.diagnostics.debug@4.3.0
runtime.unix.system.io.filesystem@4.3.0
runtime.unix.system.net.primitives@4.3.0
runtime.unix.system.net.sockets@4.3.0
runtime.unix.system.private.uri@4.3.0
runtime.unix.system.runtime.extensions@4.3.0
selenium.support@3.141.0
selenium.webdriver@3.141.0
selenium.webdriver.chromedriver@134.0.6998.16500
sentry@4.0.2
servarr.fluentmigrator@3.3.2.9
servarr.fluentmigrator.abstractions@3.3.2.9
servarr.fluentmigrator.extensions.oracle@3.3.2.9
servarr.fluentmigrator.extensions.postgres@3.3.2.9
servarr.fluentmigrator.extensions.sqlanywhere@3.3.2.9
servarr.fluentmigrator.extensions.sqlserver@3.3.2.9
servarr.fluentmigrator.runner@3.3.2.9
servarr.fluentmigrator.runner.core@3.3.2.9
servarr.fluentmigrator.runner.db2@3.3.2.9
servarr.fluentmigrator.runner.firebird@3.3.2.9
servarr.fluentmigrator.runner.hana@3.3.2.9
servarr.fluentmigrator.runner.mysql@3.3.2.9
servarr.fluentmigrator.runner.oracle@3.3.2.9
servarr.fluentmigrator.runner.postgres@3.3.2.9
servarr.fluentmigrator.runner.redshift@3.3.2.9
servarr.fluentmigrator.runner.sqlanywhere@3.3.2.9
servarr.fluentmigrator.runner.sqlite@3.3.2.9
servarr.fluentmigrator.runner.sqlserver@3.3.2.9
servarr.fluentmigrator.runner.sqlserverce@3.3.2.9
sharpziplib@1.4.2
sixlabors.fonts@1.0.0-beta17
sixlabors.imagesharp@3.1.7
stylecop.analyzers@1.1.118
swashbuckle.aspnetcore.annotations@6.6.2
swashbuckle.aspnetcore.swagger@6.6.2
swashbuckle.aspnetcore.swaggergen@6.6.2
system.appcontext@4.1.0
system.appcontext@4.3.0
system.buffers@4.3.0
system.buffers@4.6.0
system.collections@4.0.11
system.collections@4.3.0
system.collections.concurrent@4.3.0
system.collections.nongeneric@4.3.0
system.collections.specialized@4.3.0
system.componentmodel@4.3.0
system.componentmodel.annotations@4.3.0
system.componentmodel.annotations@4.4.1
system.componentmodel.primitives@4.3.0
system.componentmodel.typeconverter@4.3.0
system.configuration.configurationmanager@4.4.0
system.configuration.configurationmanager@4.7.0
system.configuration.configurationmanager@6.0.1
system.console@4.3.0
system.data.sqlite.core.servarr@1.0.115.5-18
system.diagnostics.debug@4.0.11
system.diagnostics.debug@4.3.0
system.diagnostics.diagnosticsource@4.3.0
system.diagnostics.diagnosticsource@4.7.0
system.diagnostics.diagnosticsource@6.0.0
system.diagnostics.eventlog@6.0.0
system.diagnostics.tools@4.0.1
system.diagnostics.tools@4.3.0
system.diagnostics.tracesource@4.3.0
system.diagnostics.tracing@4.3.0
system.drawing.common@4.7.0
system.drawing.common@6.0.0
system.dynamic.runtime@4.0.11
system.dynamic.runtime@4.3.0
system.formats.asn1@8.0.1
system.globalization@4.0.11
system.globalization@4.3.0
system.globalization.calendars@4.3.0
system.globalization.extensions@4.3.0
system.identitymodel.tokens.jwt@6.8.0
system.io@4.1.0
system.io@4.3.0
system.io.abstractions@17.0.24
system.io.abstractions.testinghelpers@17.0.24
system.io.compression@4.3.0
system.io.compression.zipfile@4.3.0
system.io.filesystem@4.0.1
system.io.filesystem@4.3.0
system.io.filesystem.accesscontrol@5.0.0
system.io.filesystem.primitives@4.0.1
system.io.filesystem.primitives@4.3.0
system.io.pipelines@6.0.3
system.linq@4.1.0
system.linq@4.3.0
system.linq.expressions@4.1.0
system.linq.expressions@4.3.0
system.memory@4.6.2
system.net.http@4.3.0
system.net.nameresolution@4.3.0
system.net.primitives@4.3.0
system.net.sockets@4.3.0
system.objectmodel@4.0.12
system.objectmodel@4.3.0
system.private.uri@4.3.0
system.reflection@4.1.0
system.reflection@4.3.0
system.reflection.emit@4.0.1
system.reflection.emit@4.3.0
system.reflection.emit.ilgeneration@4.0.1
system.reflection.emit.ilgeneration@4.3.0
system.reflection.emit.lightweight@4.0.1
system.reflection.emit.lightweight@4.3.0
system.reflection.extensions@4.0.1
system.reflection.extensions@4.3.0
system.reflection.metadata@1.5.0
system.reflection.metadata@1.6.0
system.reflection.primitives@4.0.1
system.reflection.primitives@4.3.0
system.reflection.typeextensions@4.1.0
system.reflection.typeextensions@4.3.0
system.reflection.typeextensions@4.7.0
system.resources.resourcemanager@4.0.1
system.resources.resourcemanager@4.3.0
system.runtime@4.1.0
system.runtime@4.3.0
system.runtime.caching@4.7.0
system.runtime.compilerservices.unsafe@4.4.0
system.runtime.compilerservices.unsafe@4.5.0
system.runtime.compilerservices.unsafe@6.0.0
system.runtime.extensions@4.1.0
system.runtime.extensions@4.3.0
system.runtime.handles@4.0.1
system.runtime.handles@4.3.0
system.runtime.interopservices@4.1.0
system.runtime.interopservices@4.3.0
system.runtime.interopservices.runtimeinformation@4.0.0
system.runtime.interopservices.runtimeinformation@4.3.0
system.runtime.loader@4.3.0
system.runtime.numerics@4.3.0
system.runtime.serialization.formatters@4.3.0
system.runtime.serialization.primitives@4.1.1
system.runtime.serialization.primitives@4.3.0
system.security.accesscontrol@4.7.0
system.security.accesscontrol@5.0.0
system.security.accesscontrol@6.0.0
system.security.claims@4.3.0
system.security.cryptography.algorithms@4.3.0
system.security.cryptography.cng@4.3.0
system.security.cryptography.cng@4.5.0
system.security.cryptography.csp@4.3.0
system.security.cryptography.encoding@4.3.0
system.security.cryptography.openssl@4.3.0
system.security.cryptography.pkcs@8.0.0
system.security.cryptography.primitives@4.3.0
system.security.cryptography.protecteddata@4.4.0
system.security.cryptography.protecteddata@4.7.0
system.security.cryptography.protecteddata@6.0.0
system.security.cryptography.x509certificates@4.3.0
system.security.permissions@4.7.0
system.security.permissions@6.0.0
system.security.principal@4.3.0
system.security.principal.windows@4.3.0
system.security.principal.windows@4.7.0
system.security.principal.windows@5.0.0
system.serviceprocess.servicecontroller@6.0.1
system.text.encoding@4.0.11
system.text.encoding@4.3.0
system.text.encoding.codepages@6.0.0
system.text.encoding.extensions@4.0.11
system.text.encoding.extensions@4.3.0
system.text.encodings.web@6.0.0
system.text.json@5.0.2
system.text.json@6.0.0
system.text.json@6.0.10
system.text.regularexpressions@4.1.0
system.text.regularexpressions@4.3.0
system.threading@4.0.11
system.threading@4.3.0
system.threading.channels@6.0.0
system.threading.tasks@4.0.11
system.threading.tasks@4.3.0
system.threading.tasks.extensions@4.0.0
system.threading.tasks.extensions@4.3.0
system.threading.tasks.extensions@4.5.4
system.threading.threadpool@4.3.0
system.threading.timer@4.3.0
system.valuetuple@4.4.0
system.valuetuple@4.6.1
system.windows.extensions@4.7.0
system.windows.extensions@6.0.0
system.xml.readerwriter@4.0.11
system.xml.readerwriter@4.3.0
system.xml.xdocument@4.0.11
system.xml.xdocument@4.3.0
system.xml.xmldocument@4.3.0
taglibsharp-lidarr@2.2.0.19
"

inherit dotnet-pkg systemd
if [[ ${PV} = *9999* ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/Readarr/Readarr.git"
	EGIT_BRANCH="develop"
	S="${WORKDIR}/${P}"
	GITHUB_SRC=""
	DEPS_SRC=""
else
	KEYWORDS="amd64"
	S="${WORKDIR}/Readarr-${PV}"
	GITHUB_SRC="
	https://github.com/Readarr/Readarr/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	DEPS_SRC="
	https://github.com/PF4Public/gentoo-overlay/releases/download/readarr/${PV}/${P}-deps.tar.xz"
fi

DESCRIPTION="Readarr is an ebook and audiobook manager for usenet and bit-torrent users"
HOMEPAGE="https://readarr.com"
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

DOTNET_PKG_PROJECTS=( "src/Readarr.sln" )
DOTNET_PKG_BAD_PROJECTS=(
	"src/NzbDrone.Api.Test/Readarr.Api.Test.csproj"
	"src/NzbDrone.Automation.Test/Readarr.Automation.Test.csproj"
	"src/NzbDrone.Common.Test/Readarr.Common.Test.csproj"
	"src/NzbDrone.Core.Test/Readarr.Core.Test.csproj"
	"src/NzbDrone.Host.Test/Readarr.Host.Test.csproj"
	"src/NzbDrone.Integration.Test/Readarr.Integration.Test.csproj"
	"src/NzbDrone.Libraries.Test/Readarr.Libraries.Test.csproj"
	"src/NzbDrone.Mono.Test/Readarr.Mono.Test.csproj"
	"src/NzbDrone.Test.Common/Readarr.Test.Common.csproj"
	"src/NzbDrone.Test.Dummy/Readarr.Test.Dummy.csproj"
	"src/NzbDrone.Update.Test/Readarr.Update.Test.csproj"
	"src/NzbDrone.Windows.Test/Readarr.Windows.Test.csproj"
	"src/NzbDrone.Windows/Readarr.Windows.csproj"
	"src/ServiceHelpers/ServiceInstall/ServiceInstall.csproj"
	"src/ServiceHelpers/ServiceUninstall/ServiceUninstall.csproj"
)

RDEPEND="
	acct-group/readarr
	acct-user/readarr
	dev-db/sqlite
	media-video/mediainfo
"
BDEPEND="
	sys-apps/yarn
"

PATCHES=(
	"${FILESDIR}/look-up-package_info-in-the-startup-folder.patch"
	"${FILESDIR}/drop-packageSourceMapping.patch"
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

	systemd_newunit "${FILESDIR}/readarr.service" "readarr.service"
	newinitd "${FILESDIR}/readarr.init" "readarr"
}
