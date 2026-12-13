LOCAL_PATH := $(call my-dir)

## Build and run dtbtool
DTBTOOL := $(HOST_OUT_EXECUTABLES)/dtbToolCM$(HOST_EXECUTABLE_SUFFIX)
INSTALLED_DTIMAGE_TARGET := $(PRODUCT_OUT)/dt.img

ifneq ($(TARGET_KERNEL_ARCH),)
KERNEL_ARCH := $(TARGET_KERNEL_ARCH)
else
KERNEL_ARCH := $(TARGET_ARCH)
endif

$(INSTALLED_DTIMAGE_TARGET): $(DTBTOOL) $(INSTALLED_KERNEL_HEADERS) $(INSTALLED_KERNEL_TARGET)
	$(call pretty,"Target dt image: $(INSTALLED_DTIMAGE_TARGET)")
	$(hide) $(DTBTOOL) -o $(INSTALLED_DTIMAGE_TARGET) -s $(BOARD_KERNEL_PAGESIZE) -p $(KERNEL_OUT)/scripts/dtc/ $(KERNEL_OUT)/arch/$(KERNEL_ARCH)/boot/dts/
	@echo -e ${CL_CYN}"Made DT image: $@"${CL_RST}


## Some S-Boot builds hang before the kernel console when the ramdisk is
## small (seen on the SM-J100H). The kernel's initramfs unpacker skips NUL
## padding, so a device can ask for the ramdisk to be padded to a minimum
## size with BOARD_RAMDISK_MIN_SIZE (bytes).
ifneq ($(BOARD_RAMDISK_MIN_SIZE),)
SCX35_PADDED_RAMDISK := $(PRODUCT_OUT)/ramdisk-padded.img
$(SCX35_PADDED_RAMDISK): $(INSTALLED_RAMDISK_TARGET)
	$(hide) cp $< $@
	$(hide) if [ $$(stat -c %s $@) -lt $(BOARD_RAMDISK_MIN_SIZE) ]; then truncate -s $(BOARD_RAMDISK_MIN_SIZE) $@; fi
SCX35_BOOT_RAMDISK_ARGS := --ramdisk $(SCX35_PADDED_RAMDISK)
endif

## Pack the legacy Spreadtrum boot image: Android 12 no longer puts the kernel
## and the separate DT image in INTERNAL_BOOTIMAGE_ARGS, so pass them here.
## Samsung's S-Boot wants the SEANDROIDENFORCE footer.
$(INSTALLED_BOOTIMAGE_TARGET): $(MKBOOTIMG) $(INTERNAL_BOOTIMAGE_FILES) $(INSTALLED_DTIMAGE_TARGET) $(INSTALLED_KERNEL_TARGET) $(SCX35_PADDED_RAMDISK)
	$(call pretty,"Target boot image: $@")
	$(hide) $(MKBOOTIMG) --kernel $(INSTALLED_KERNEL_TARGET) $(INTERNAL_BOOTIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) $(BOARD_MKBOOTIMG_ARGS) $(SCX35_BOOT_RAMDISK_ARGS) --dt $(INSTALLED_DTIMAGE_TARGET) --output $@
	$(hide) printf "SEANDROIDENFORCE\n" >> $@
	$(hide) $(call assert-max-image-size,$@,$(BOARD_BOOTIMAGE_PARTITION_SIZE),raw)
	@echo -e ${CL_CYN}"Made boot image: $@"${CL_RST}

## Let Android 12 assemble the recovery ramdisk, then repack it with the DT
## image and the footer.
$(INSTALLED_RECOVERYIMAGE_TARGET): $(MKBOOTIMG) $(INSTALLED_DTIMAGE_TARGET) \
		$(recovery_ramdisk) \
		$(recovery_kernel)
	$(hide) $(call build-recoveryimage-target, $@, $(recovery_kernel))
	@echo -e ${CL_CYN}"----- Making recovery image ------"${CL_RST}
	$(hide) $(MKBOOTIMG) $(INTERNAL_RECOVERYIMAGE_ARGS) $(INTERNAL_MKBOOTIMG_VERSION_ARGS) $(BOARD_MKBOOTIMG_ARGS) --dt $(INSTALLED_DTIMAGE_TARGET) --output $@
	$(hide) printf "SEANDROIDENFORCE\n" >> $@
	$(hide) $(call assert-max-image-size,$@,$(BOARD_RECOVERYIMAGE_PARTITION_SIZE),raw)
	@echo -e ${CL_CYN}"Made recovery image: $@"${CL_RST}
