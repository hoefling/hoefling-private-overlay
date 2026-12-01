EAPI=9

inherit go-module shell-completion toolchain-funcs

DESCRIPTION="Tool for interacting with remote container images and registries"
HOMEPAGE="https://github.com/google/go-containerregistry"

if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://github.com/google/go-containerregistry.git"
else
	SRC_URI="https://github.com/google/go-containerregistry/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"
	S="${WORKDIR}/go-containerregistry-${PV}"
	KEYWORDS="~amd64 ~arm64"
fi

# crane itself is Apache-2.0; vendored deps add BSD and MIT
LICENSE="Apache-2.0 BSD MIT"
SLOT="0"

BDEPEND=">=dev-lang/go-1.25.0:="

src_compile() {
	local pkg="github.com/google/go-containerregistry"
	local ver="${PV}"
	[[ ${PV} == 9999 ]] && ver="$(git -C "${S}" describe --tags --always 2>/dev/null || echo 9999)"

	GOWORK=off \
	GOTOOLCHAIN=local \
	CGO_ENABLED=0 \
	ego build \
		-mod=vendor \
		-trimpath \
		-ldflags "-X ${pkg}/cmd/crane/cmd.Version=${ver} -X ${pkg}/pkg/v1/remote/transport.Version=${ver}" \
		-o crane \
		./cmd/crane

	if ! tc-is-cross-compiler; then
		local sh
		for sh in bash zsh fish; do
			./crane completion ${sh} > crane.${sh} || die
		done
	fi
}

src_install() {
	dobin crane
	dodoc cmd/crane/README.md cmd/crane/recipes.md
	docinto commands
	dodoc cmd/crane/doc/*.md

	if ! tc-is-cross-compiler; then
		newbashcomp crane.bash crane
		newzshcomp crane.zsh _crane
		newfishcomp crane.fish crane.fish
	fi
}
