# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit linux-info readme.gentoo-r1 systemd

# PV is the tag of the NetBird container image. Use -rN for changes to our files.
DESCRIPTION="NetBird VPN client in a rootless Podman container"
HOMEPAGE="https://netbird.io/ https://github.com/netbirdio/netbird"
S="${WORKDIR}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+gateway +login socks"

RDEPEND="
	>=app-containers/podman-6.0
	>=sys-apps/systemd-258
	gateway? (
		net-misc/networkmanager[tools]
		net-vpn/wireguard-tools
		sys-apps/iproute2
	)
	login? (
		x11-libs/libnotify
		x11-misc/xdg-utils
	)
"

pkg_setup() {
	local CONFIG_CHECK="~TUN ~USER_NS"
	use gateway && CONFIG_CHECK+=" ~WIREGUARD ~NF_TABLES ~NF_TABLES_IPV4 ~NFT_CT ~NFT_NAT ~NFT_MASQ"
	linux-info_pkg_setup
}

src_compile() {
	sed "s/@PV@/${PV}/" "${FILESDIR}"/quadlet/netbird.container > netbird.container || die
}

src_install() {
	local quadlets=/usr/share/containers/systemd/users
	local dropins=${quadlets}/netbird.container.d

	insinto ${quadlets}
	doins netbird.container
	dobin "${FILESDIR}"/netbird-rootless

	if use gateway; then
		doins "${FILESDIR}"/quadlet/netbird-gw.{build,container}
		insinto ${dropins}
		newins "${FILESDIR}"/quadlet/netbird-gateway.conf 50-gateway.conf
		insinto /usr/share/netbird-rootless
		doins -r "${FILESDIR}"/gateway
		exeinto /usr/lib/NetworkManager/dispatcher.d
		doexe "${FILESDIR}"/50-netbird-rootless
	fi

	if use login; then
		insinto ${dropins}
		newins "${FILESDIR}"/quadlet/netbird-login.conf 50-login.conf
		systemd_douserunit "${FILESDIR}"/netbird-login.service
		exeinto /usr/libexec/netbird-rootless
		doexe "${FILESDIR}"/netbird-login
	fi

	if use socks; then
		insinto ${quadlets}
		doins "${FILESDIR}"/quadlet/netbird-socks.{build,container}
		insinto ${dropins}
		newins "${FILESDIR}"/quadlet/netbird-socks.conf 50-socks.conf
		insinto /usr/share/netbird-rootless
		doins -r "${FILESDIR}"/socks
	fi

	readme.gentoo_create_doc
}

pkg_postinst() {
	readme.gentoo_print_elog

	if use gateway && has_version "net-misc/networkmanager[systemd]"; then
		elog "The NetworkManager switch needs this service once:"
		elog "  systemctl enable NetworkManager-dispatcher.service"
	fi
}
