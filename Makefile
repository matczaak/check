THEOS ?= $(HOME)/theos
TARGET = iphone:clang:10.3:6.0
ARCHS = armv7 armv7s
FINALPACKAGE = 1

include $(THEOS)/makefiles/common.mk

APPLICATION_NAME = Check
Check_BUNDLE_NAME = Check
Check_INSTALL_PATH = /Applications
Check_CODESIGN_FLAGS = -Sentitlements.plist

SF_FILES = $(filter-out vendor/stockfish11/main.cpp, $(wildcard vendor/stockfish11/*.cpp) $(wildcard vendor/stockfish11/syzygy/*.cpp))

Check_FILES = src/main.m src/CKAppDelegate.m \
	src/Core/CKCompatMem.c src/Core/CKCompatABI.cpp \
	src/Core/CKPosition.cpp src/Core/CKPGN.cpp \
	src/Core/CKChessBridge.mm src/Core/CKLocalStockfish.mm src/Core/CKFairPlayGuard.m \
	src/Theme/CKThemeManager.m src/Theme/CKSoundManager.m src/Theme/CKChromeControls.m \
	src/Network/CKHTTPClient.m src/Network/CKNDJSONStream.m src/Network/CKAuthManager.m src/Network/CKWiFiLoginServer.m src/Network/CKLichessAPI.m \
	src/Data/CKDatabase.m src/Data/CKLearnCatalog.m \
	src/Board/CKAnnotationLayer.m src/Board/CKBoardView.m src/Board/CKClockView.m src/Board/CKEvalBarView.m \
	src/UI/CKRootContainerVC.m src/UI/CKPlayerProfilePopup.m src/UI/CKGameVC.m src/UI/CKPlayLobbyVC.m src/UI/CKPuzzlesVC.m src/UI/CKLearnLessonVC.m src/UI/CKPracticeVC.m src/UI/CKLearnCoordinateVC.m src/UI/CKLearnVC.m src/UI/CKWatchVC.m src/UI/CKAtelierVC.m src/UI/CKAnalysisVC.m src/UI/CKClubVC.m \
	$(SF_FILES)

Check_FRAMEWORKS = UIKit Foundation CoreGraphics QuartzCore AudioToolbox AVFoundation Security SystemConfiguration CoreText
Check_LIBRARIES = z sqlite3 c++

Check_CFLAGS = -fobjc-arc -miphoneos-version-min=6.0 -O2 -Isrc -Isrc/Core -Isrc/Theme -Isrc/Network -Isrc/Data -Isrc/Board -Isrc/UI -Wall -Wextra -Wno-unused-parameter
src/Core/CKCompatMem.c_CFLAGS = -fno-builtin -miphoneos-version-min=6.0 -O3
Check_CCFLAGS = -fno-modules -fno-exceptions -fno-rtti -fno-sized-deallocation -fno-stack-check -std=c++11 -stdlib=libc++ -miphoneos-version-min=6.0 -O3 -Isrc -Isrc/Core -Ivendor/stockfish11 -Wall -Wextra -Wno-unused-parameter -Wno-range-loop-construct
Check_OBJCCFLAGS = -fno-modules -fno-exceptions -fno-rtti -fno-sized-deallocation -fno-stack-check -fobjc-arc -std=c++11 -stdlib=libc++ -miphoneos-version-min=6.0 -O3 -Isrc -Isrc/Core -Ivendor/stockfish11
Check_LDFLAGS = -miphoneos-version-min=6.0 -Wl,-dead_strip

include $(THEOS_MAKE_PATH)/application.mk
