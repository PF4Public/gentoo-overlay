# Build image for the release workflows: a stage3 base carrying a
# pre-synced portage tree, so no 'emerge --sync' is needed at build time.
#
# The official gentoo/stage3 image ships a portage snapshot that is stale by
# the time a build runs; the current workaround is a live 'emerge --sync' per
# build job (slow, and it can fail). The gentoo/portage image is kept in sync
# by Gentoo infra, so copying its tree in is both faster and more reliable.
#
# Both bases are pinned to dated tags (immutable, unlike :latest): the tree
# must stay still, because it moves against the live binhost - a stable
# revision the tree knows but the binhost has not published yet forces a
# source build that can be unresolvable. ci-image-check validates candidate
# dates against the binhost (weekly, and on demand) and pins the newest
# working one here.

# the ARGs must sit before the first FROM (global scope) to be visible in
# both FROM lines and overridable via --build-arg
# name the portage image (date = the tree cut date)
ARG PORTAGE_TAG=20261130
# the stage3 base (openrc, not the systemd variant); ci-image-check moves it
# to the newest weekly tag once it validates against the current portage pin
ARG STAGE3_TAG=amd64-openrc-20261130
FROM gentoo/portage:${PORTAGE_TAG} AS portage
FROM gentoo/stage3:${STAGE3_TAG}

# copy the entire portage volume in
COPY --from=portage /var/db/repos/gentoo /var/db/repos/gentoo
