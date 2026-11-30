SWIFTC ?= swiftc
NATIVE_SWIFTC ?= $(SWIFTC)
CLANG ?= clang
GNUSTEP_CONFIG ?= $(or $(wildcard ../.projectcenter-build/install/bin/gnustep-config),gnustep-config)
BUILD_DIR ?= .build/smoke

GNUSTEP_HEADERS := $(shell "$(GNUSTEP_CONFIG)" --variable=GNUSTEP_SYSTEM_HEADERS)
GNUSTEP_LIBRARIES := $(shell "$(GNUSTEP_CONFIG)" --variable=GNUSTEP_SYSTEM_LIBRARIES)
GNUSTEP_OBJC_FLAGS := $(shell "$(GNUSTEP_CONFIG)" --objc-flags)
MODULE_DIR := Sources/CGNUstepObjC
SWIFT_IMPORT_FLAGS := -I $(MODULE_DIR) -Xcc "-I$(GNUSTEP_HEADERS)"
SWIFT_BUILD_FLAGS := -swift-version 6 -module-cache-path "$(BUILD_DIR)/module-cache" $(SWIFTFLAGS)
LIBRARY_SOURCES := $(wildcard Sources/GNUstepSwift/*.swift)
EXAMPLE_SOURCES := $(wildcard Examples/SwiftView/*.swift)
APPKIT_MODULE_MAP ?= $(or $(wildcard $(GNUSTEP_HEADERS)/AppKit/module.modulemap),../libs-gui/Headers/AppKit/module.modulemap)
NATIVE_SOURCES := $(wildcard Examples/NativeSwiftView/*.swift)

.DELETE_ON_ERROR:
.PHONY: all check check-native
all: $(BUILD_DIR)/swift-view

check: all
	LD_LIBRARY_PATH="$(GNUSTEP_LIBRARIES)$${LD_LIBRARY_PATH:+:$$LD_LIBRARY_PATH}" "$(BUILD_DIR)/swift-view"

check-native: $(BUILD_DIR)/native-swift-view
	LD_LIBRARY_PATH="$(GNUSTEP_LIBRARIES)$${LD_LIBRARY_PATH:+:$$LD_LIBRARY_PATH}" "$(BUILD_DIR)/native-swift-view"

$(BUILD_DIR):
	mkdir -p "$@"

$(BUILD_DIR)/libGNUstepSwift.a $(BUILD_DIR)/GNUstepSwift.swiftmodule &: $(LIBRARY_SOURCES) $(MODULE_DIR)/module.modulemap $(MODULE_DIR)/Runtime.h | $(BUILD_DIR)
	"$(SWIFTC)" $(SWIFT_BUILD_FLAGS) $(SWIFT_IMPORT_FLAGS) -parse-as-library \
		-module-name GNUstepSwift -emit-module -emit-module-path "$(BUILD_DIR)/GNUstepSwift.swiftmodule" \
		-emit-library -static $(LIBRARY_SOURCES) -o "$(BUILD_DIR)/libGNUstepSwift.a"

$(BUILD_DIR)/main.o: Examples/SwiftView/main.m | $(BUILD_DIR)
	"$(CLANG)" $(GNUSTEP_OBJC_FLAGS) -c "$<" -o "$@"

$(BUILD_DIR)/native-main.o: Examples/NativeSwiftView/main.m | $(BUILD_DIR)
	"$(CLANG)" $(GNUSTEP_OBJC_FLAGS) -c "$<" -o "$@"

$(BUILD_DIR)/swift-view: $(EXAMPLE_SOURCES) $(BUILD_DIR)/libGNUstepSwift.a $(BUILD_DIR)/GNUstepSwift.swiftmodule $(BUILD_DIR)/main.o
	"$(SWIFTC)" $(SWIFT_BUILD_FLAGS) $(SWIFT_IMPORT_FLAGS) -parse-as-library \
		-I "$(BUILD_DIR)" -L "$(BUILD_DIR)" -L "$(GNUSTEP_LIBRARIES)" \
		$(EXAMPLE_SOURCES) "$(BUILD_DIR)/main.o" -lGNUstepSwift -lgnustep-gui -lgnustep-base -lobjc -o "$@"

$(BUILD_DIR)/native-swift-view: $(NATIVE_SOURCES) $(APPKIT_MODULE_MAP) $(BUILD_DIR)/native-main.o
	"$(NATIVE_SWIFTC)" $(SWIFT_BUILD_FLAGS) -parse-as-library -module-name GNUstepNativeSwiftView \
		-gnustep-objc-interop -Xfrontend -disable-objc-attr-requires-foundation-module \
		-Xcc "-I$(GNUSTEP_HEADERS)" -Xcc "-fmodule-map-file=$(abspath $(APPKIT_MODULE_MAP))" \
		-L "$(GNUSTEP_LIBRARIES)" $(NATIVE_SOURCES) "$(BUILD_DIR)/native-main.o" \
		-lgnustep-gui -lgnustep-base -lobjc -o "$@"

-include $(BUILD_DIR)/main.d $(BUILD_DIR)/native-main.d
