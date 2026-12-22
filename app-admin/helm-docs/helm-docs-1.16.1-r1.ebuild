EAPI=9

inherit go-module shell-completion toolchain-funcs

DESCRIPTION="Generate markdown documentation for Helm charts from values and chart metadata"
HOMEPAGE="https://github.com/norwoodj/helm-docs"
SRC_URI="
	https://github.com/norwoodj/helm-docs/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/hoefling/helm-docs-ebuild-deps/releases/download/v${PV}/${P}-deps.tar.gz
"

# helm-docs itself is GPL-3+; vendored deps add Apache-2.0, BSD, BSD-2 and MIT
LICENSE="GPL-3+ Apache-2.0 BSD BSD-2 MIT"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

BDEPEND=">=dev-lang/go-1.27.0:="

src_compile() {
	GOWORK=off \
	GOTOOLCHAIN=local \
	CGO_ENABLED=0 \
	ego build \
		-mod=vendor \
		-trimpath \
		-ldflags "-X main.version=${PV}" \
		-o helm-docs \
		./cmd/helm-docs

	if ! tc-is-cross-compiler; then
		local sh
		for sh in bash zsh fish; do
			./helm-docs completion ${sh} > helm-docs.${sh} || die
		done
	fi
}

src_test() {
	GOWORK=off \
	GOTOOLCHAIN=local \
	CGO_ENABLED=0 \
	ego test -mod=vendor ./...
}

src_install() {
	dobin helm-docs
	dodoc README.md CHANGELOG.md

	if ! tc-is-cross-compiler; then
		newbashcomp helm-docs.bash helm-docs
		newzshcomp helm-docs.zsh _helm-docs
		newfishcomp helm-docs.fish helm-docs.fish
	fi
}
