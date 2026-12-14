# Copyright (C) 2017 The Lineage Project
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

LOCAL_PATH := device/samsung/scx35-common

DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay-lineage

# Default USB configuration
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
	persist.sys.usb.config=mtp

# Audio
PRODUCT_PACKAGES += \
	audio.r_submix.default \
	audio_effects_vendor.conf \
	audio_policy_configuration.xml \
	audio.primary.sc8830 \
	libaudio-resampler

# J1 vendor blobs provide their own audio_para, codec_pga.xml and tiny_hw.xml.
PRODUCT_PACKAGES += audio_hw.xml
ifneq ($(SCX35_DEVICE_AUDIO_CONFIGS),true)
PRODUCT_PACKAGES += audio_para codec_pga.xml tiny_hw.xml
endif

# audio_policy_configuration.xml pulls these in with XInclude, so they have
# to be installed next to it.
PRODUCT_COPY_FILES += \
	frameworks/av/services/audiopolicy/config/a2dp_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/a2dp_audio_policy_configuration.xml \
	frameworks/av/services/audiopolicy/config/usb_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/usb_audio_policy_configuration.xml \
	frameworks/av/services/audiopolicy/config/r_submix_audio_policy_configuration.xml:$(TARGET_COPY_OUT_VENDOR)/etc/r_submix_audio_policy_configuration.xml \
	frameworks/av/services/audiopolicy/config/audio_policy_volumes.xml:$(TARGET_COPY_OUT_VENDOR)/etc/audio_policy_volumes.xml \
	frameworks/av/services/audiopolicy/config/default_volume_tables.xml:$(TARGET_COPY_OUT_VENDOR)/etc/default_volume_tables.xml

# Bluetooth
PRODUCT_PACKAGES += \
	bluetooth.default \
	libbt-vendor

# Codecs
PRODUCT_PACKAGES += \
	libcolorformat_switcher \
	libstagefrighthw \
	libstagefright_sprd_mpeg4dec \
	libstagefright_sprd_mpeg4enc \
	libstagefright_sprd_h264dec \
	libstagefright_sprd_h264enc \
	libstagefright_sprd_vpxdec \
	libstagefright_sprd_aacdec \
	libstagefright_sprd_mp3dec

# seccomp
PRODUCT_COPY_FILES += \
	device/samsung/scx35-common/seccomp/mediacodec-seccomp.policy:$(TARGET_COPY_OUT_VENDOR)/etc/seccomp_policy/mediacodec.policy

# Media config
PRODUCT_PACKAGES += \
	media_codecs.xml

MEDIA_XML_CONFIGS := \
	frameworks/av/media/libstagefright/data/media_codecs_google_audio.xml \
	frameworks/av/media/libstagefright/data/media_codecs_google_video_le.xml \
	frameworks/av/media/libstagefright/data/media_codecs_google_telephony.xml

PRODUCT_COPY_FILES += \
	$(foreach f,$(MEDIA_XML_CONFIGS),$(f):$(TARGET_COPY_OUT_VENDOR)/etc/$(notdir $(f)))

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/system/etc/init/android.hardware.sensors@1.0-service.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/zz-scx35-sensors.rc


# Common compatibility libraries
PRODUCT_PACKAGES += \
	libion_shim \
	libgps_shim \
	libstlport


# GPS
PRODUCT_PACKAGES += \
	libgpspc \
	libefuse \
	gps.conf \
	gps.xml

# HWC
PRODUCT_PACKAGES += \
	libHWCUtils \
	gralloc.sc8830 \
    hwcomposer.sc8830 \
    sprd_gsp.sc8830 \
	libmemoryheapion \
	libion_sprd \
	memtrack.sc8830

# System init.rc files
PRODUCT_PACKAGES += \
	gpsd.rc \
	macloader.rc \
	wpa_supplicant.rc

# Rootdir files
PRODUCT_PACKAGES += \
	init.board.rc \
	init.wifi.rc \
	init.sc8830.rc \
	init.sc8830.usb.rc \
	ueventd.sc8830.rc

# Recovery: blocking FunctionFS transport for adbd and sideload.
PRODUCT_COPY_FILES += \
	$(LOCAL_PATH)/rootdir/init.recovery.sc8830.rc:$(TARGET_COPY_OUT_RECOVERY)/root/init.recovery.sc8830.rc

# Lights
PRODUCT_PACKAGES += \
	lights.sc8830

# Camera config
PRODUCT_PROPERTY_OVERRIDES += \
	camera.disable_zsl_mode=1

# Wifi
PRODUCT_PACKAGES += \
	wpa_supplicant \
	wpa_supplicant.conf \
	hostapd \
	macloader \
	libandroid_net \
	wpa_supplicant_overlay.conf \
	p2p_supplicant_overlay.conf

# Disable treble OMX
PRODUCT_PROPERTY_OVERRIDES += \
	persist.media.treble_omx=false

# ART: the 3.10 kernels now provide memfd_create(), so ART can keep a JIT code
# cache again. JIT plus profiles lets bg-dexopt compile what apps really use
# (speed-profile), which is much smoother than running quickened code forever.
PRODUCT_PROPERTY_OVERRIDES += \
	dalvik.vm.usejit=true \
	dalvik.vm.usejitprofiles=true \
	dalvik.vm.dex2oat-flags=--no-watch-dog \
	pm.dexopt.first-boot=verify \
	pm.dexopt.boot-after-ota=verify \
	pm.dexopt.install=speed-profile \
	pm.dexopt.bg-dexopt=speed-profile \
	pm.dexopt.inactive=verify

# Go devices get pm.dexopt.shared from go_defaults_common.prop, and Android 12
# rejects a second, different value for the same property.
ifneq ($(SCX35_LOW_RAM),true)
PRODUCT_PROPERTY_OVERRIDES += \
	pm.dexopt.shared=speed
endif

# Compile the boot image and system server ahead of time.  Interpreting them
# is far too slow on a single-core-class SC7730SE, and the RAM saved by
# quickening does not pay for the jank.
ifneq ($(SCX35_LOW_RAM),true)
PRODUCT_DEX_PREOPT_BOOT_FLAGS += --compiler-filter=speed
PRODUCT_SYSTEM_SERVER_COMPILER_FILTER := speed
endif

# HIDL (HAL Interface Definition Language)
include $(LOCAL_PATH)/hidl.mk

# Performance
PRODUCT_PROPERTY_OVERRIDES += \
	sys.use_fifo_ui=1

# Permissions
PERMISSIONS_XML_FILES := \
	frameworks/native/data/etc/android.hardware.bluetooth_le.xml \
	frameworks/native/data/etc/android.hardware.location.gps.xml \
	frameworks/native/data/etc/android.hardware.wifi.xml \
	frameworks/native/data/etc/android.hardware.wifi.direct.xml \
	frameworks/native/data/etc/android.hardware.touchscreen.multitouch.xml \
	frameworks/native/data/etc/android.software.sip.xml \
	frameworks/native/data/etc/android.hardware.usb.accessory.xml \
	frameworks/native/data/etc/android.hardware.camera.autofocus.xml \
	frameworks/native/data/etc/android.hardware.camera.front.xml \
	frameworks/native/data/etc/android.software.midi.xml

ifneq ($(SCX35_LOW_RAM),true)
PERMISSIONS_XML_FILES += frameworks/native/data/etc/handheld_core_hardware.xml
endif

PRODUCT_COPY_FILES += \
	$(foreach f,$(PERMISSIONS_XML_FILES),$(f):$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/$(notdir $(f)))

# sdcardfs
PRODUCT_PROPERTY_OVERRIDES += \
	ro.sys.sdcardfs=true

# Dalvik heap config
ifneq ($(SCX35_LOW_RAM),true)
$(call inherit-product, frameworks/native/build/tablet-7in-hdpi-1024-dalvik-heap.mk)
endif

# Debug build configuration
ifneq ($(filter eng userdebug,$(TARGET_BUILD_VARIANT)),)
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
	persist.sys.root_access=1

PRODUCT_PROPERTY_OVERRIDES += \
	persist.sys.usb.config=mtp,adb
endif

# Memory configuration. Devices with 512 MB set SCX35_LOW_RAM and inherit
# go_defaults_512.mk themselves.
ifneq ($(SCX35_LOW_RAM),true)
PRODUCT_PROPERTY_OVERRIDES += \
	ro.config.low_ram=false
endif
PRODUCT_PROPERTY_OVERRIDES += \
	ro.statsd.enable=false

# Keep ART footprint small without inheriting Android Go memory policy.
PRODUCT_ALWAYS_PREOPT_EXTRACTED_APK := true
PRODUCT_ART_TARGET_INCLUDE_DEBUG_BUILD := false
PRODUCT_MINIMIZE_JAVA_DEBUG_INFO := true
