EAPI=9

inherit go-module shell-completion toolchain-funcs

DESCRIPTION="Generate JSON schemas for Helm charts from values files"
HOMEPAGE="https://github.com/dadav/helm-schema"
SRC_URI="
	https://github.com/dadav/helm-schema/archive/refs/tags/${PV}.tar.gz -> ${P}.tar.gz
	https://github.com/hoefling/helm-schema-ebuild-deps/releases/download/${PV}/${P}-deps.tar.gz
"

# helm-schema itself is MIT, but it links in helm-docs, which is GPL-3+;
# the other vendored deps add Apache-2.0, BSD, BSD-2 and MIT
LICENSE="MIT GPL-3+ Apache-2.0 BSD BSD-2"
SLOT="0"
KEYWORDS="~amd64 ~arm64"

BDEPEND=">=dev-lang/go-1.26.0:="

src_compile() {
	# no version ldflag needed: upstream hardcodes it in cmd/helm-schema/version.go
	GOWORK=off \
	GOTOOLCHAIN=local \
	CGO_ENABLED=0 \
	ego build \
		-mod=vendor \
		-trimpath \
		-o helm-schema \
		./cmd/helm-schema

	if ! tc-is-cross-compiler; then
		local sh
		for sh in bash zsh fish; do
			./helm-schema completion ${sh} > helm-schema.${sh} || die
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
	dobin helm-schema
	dodoc README.md

	if ! tc-is-cross-compiler; then
		newbashcomp helm-schema.bash helm-schema
		newzshcomp helm-schema.zsh _helm-schema
		newfishcomp helm-schema.fish helm-schema.fish
	fi
}
