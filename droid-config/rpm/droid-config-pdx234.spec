# These and other macros are documented in ../droid-configs-device/droid-configs.inc
# Feel free to cleanup this file by removing comments, once you have memorised them ;)

%define device pdx234
%define vendor sony

%define vendor_pretty Sony
%define device_pretty Xperia 1 V

# Base is LineageOS 23.2 (Android 16): also package droid-configs-device/sparse-16, which
# disables cameraserver and other Android services and carries gbinder.conf for API level 36.
%define android_version_major 16

# Community HW adaptations need this
%define community_adaptation 1

# Pixel ratio 1.0 was originally jolla phone with 245ppi, and the devices
# should roughly have their ppi compared to that. Large displays can use
# bigger ratio if seen fit. Values are with 0.25 increments.
%define pixel_ratio 2.5

# sparse/etc/ofono/binder.conf (from droid-configs-device) replaces the generic ofono binder
# config; tags placed before the include so they land in the main package's preamble.
Provides: ofono-configs
Obsoletes: ofono-configs-binder
Conflicts: ofono-configs-binder

# The service managers in /usr/libexec/droid-hybris/overrides are Android binaries that run against
# Android's own libraries; without this rpm would require those libraries from Sailfish packages.
# system/lib64/libmiscta.so is an Android library too (packages/libmiscta-readonly).
%global __requires_exclude_from ^/usr/libexec/droid-hybris/(overrides|system)/.*$
%global __provides_exclude_from ^/usr/libexec/droid-hybris/(overrides|system)/.*$

%include droid-configs-device/droid-configs.inc
%include patterns/patterns-sailfish-device-adaptation-pdx234.inc
%include patterns/patterns-sailfish-device-configuration-pdx234.inc

# IMPORTANT if you want to comment out any macros in your .spec, delete the %
# sign, otherwise they will remain defined! E.g.:
#define some_macro "I'll not be defined because I don't have % in front"

