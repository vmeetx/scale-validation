#!/usr/bin/env bash
# shellcheck disable=2329
. "$(dirname "$0")"/../util/prelude.sh

source "$(dirname "$0")"/../util/checks.sh

# flip-cuda initialises CUDA (cudaSetDevice(0)) unconditionally at startup,
# even just to print usage, so --help needs GPU access too.
check_help() {
    ./build/flip-cuda --help
}

check_hdr_flip() {
    ./build/flip-cuda --reference nvflip/images/reference.exr --test nvflip/images/test.exr --verbosity 1 |
        grep -iE 'Mean:'
}

_hdr_mean() {
    "./build/$1" --reference nvflip/images/reference.exr --test nvflip/images/test.exr --verbosity 1 --tone-mapper "$2" |
        sed -nE 's/^ *Mean: *([0-9.]+).*$/\1/p'
}

# The bundled images differ, so the mean must be nonzero, and the GPU must agree
# with the CPU. Checking only that a mean is printed would accept a wrong 0.
_tonemap_check() {
    local cpu gpu
    cpu="$(_hdr_mean flip "$1")" && gpu="$(_hdr_mean flip-cuda "$1")" || return 1
    echo "Mean: CPU ${cpu}, GPU ${gpu}"
    awk -v c="${cpu}" -v g="${gpu}" 'BEGIN { d = c - g; exit !(c > 0 && g > 0 && d < 0.001 && d > -0.001) }'
}

check_tonemap_aces() { _tonemap_check ACES; }
check_tonemap_hable() { _tonemap_check HABLE; }
check_tonemap_reinhard() { _tonemap_check REINHARD; }

check "--help smoke" check_help
check "HDR (.exr) comparison reports Mean" check_hdr_flip
check "tone-mapper ACES matches CPU" check_tonemap_aces
check "tone-mapper HABLE matches CPU" check_tonemap_hable
check "tone-mapper REINHARD matches CPU" check_tonemap_reinhard

check_exit
