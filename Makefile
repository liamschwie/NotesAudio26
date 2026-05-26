TARGET := iphone:clang:latest:14.0
ARCHS = arm64 arm64e
THEOS_PACKAGE_SCHEME = rootless
THEOS_PACKAGE_COMPRESSION = xz
INSTALL_TARGET_PROCESSES = MobileNotes


include $(THEOS)/makefiles/common.mk

TWEAK_NAME = NotesAudio26

NotesAudio26_FILES = Tweak.x
NotesAudio26_CFLAGS = -fobjc-arc
NotesAudio26_FRAMEWORKS = UIKit AVFoundation CoreMedia
NotesAudio26_LDFLAGS = -Wl,-undefined,dynamic_lookup

include $(THEOS_MAKE_PATH)/tweak.mk
