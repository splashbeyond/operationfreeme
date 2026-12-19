#!/bin/sh
# Compiles and runs the standalone pricing tests. No XCTest target exists, so each test
# script is built together with the pure Swift files it covers.
set -eu
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT

swiftc -parse-as-library \
    TapJail/RevenueCat/IntroOfferCopy.swift \
    Scripts/RunIntroOfferCopyTests.swift \
    -o "$out/intro-offer-tests"
"$out/intro-offer-tests"

swiftc -parse-as-library \
    TapJail/RevenueCat/IntroOfferCopy.swift \
    TapJail/RevenueCat/TrialTimeline.swift \
    TapJail/Shared/TimeWorthCalculator.swift \
    Scripts/RunPricingTests.swift \
    -o "$out/pricing-tests"
"$out/pricing-tests"
