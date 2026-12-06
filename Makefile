
APP_NAME     := Raymarcher
APP_ICON     := Icon

COMPILER     := g++
INCLUDE_DIR  := Includes
SOURCE_DIR   := Sources
ASSEMBLY_DIR := Assemblies
BINARY_DIR   := Binaries
OBJECT_DIR   := Objects

SHADER_DIR   := Shaders
MAP_DIR      := Map

RELEASE_DIR  := Release

TARGET       := $(BINARY_DIR)/$(APP_NAME)
PCH          := $(INCLUDE_DIR)/pch.h

TOOLCHAIN    := $(abspath $(dir $(firstword $(shell where.exe $(COMPILER) 2>nul)))/..)
FOCUS_PREFIX ?= $(TOOLCHAIN)
FOCUS_LIB    := $(abspath $(FOCUS_PREFIX)/lib/libFocus.a)

# If the compiler prefix guess is wrong, ask the compiler where it keeps libraries.
ifeq ($(wildcard $(FOCUS_LIB)),)
FOCUS_FROM_COMPILER := $(shell $(COMPILER) -print-file-name=libFocus.a)
ifneq ($(findstring /,$(FOCUS_FROM_COMPILER)),)
FOCUS_LIB := $(abspath $(firstword $(wildcard $(FOCUS_FROM_COMPILER))))
endif
endif

# Keep the expected path even when missing, so the build reports a useful error.
ifeq ($(FOCUS_LIB),)
FOCUS_LIB := $(abspath $(FOCUS_PREFIX)/lib/libFocus.a)
endif

PKGS     := glfw3 glew
CXXFLAGS := -O0 -Wall -pedantic-errors -std=c++20 \
            $(shell pkg-config --static --cflags $(PKGS)) -I$(INCLUDE_DIR)
LDLIBS   := -Wl,-Bstatic "$(FOCUS_LIB)" \
            $(shell pkg-config --static --libs $(PKGS)) -lwinpthread \
            -Wl,-Bdynamic -lopengl32 -lgdi32
LDFLAGS  := -static-libgcc -static-libstdc++

SOURCES = \
	Camera.cpp \
	Input.cpp \
	Main.cpp \
	Memory.cpp \
	Shader.cpp \
	UI.cpp \
	Window.cpp

OBJECTS       := $(SOURCES:%.cpp=$(OBJECT_DIR)/%.o)
OBJECTS       += $(OBJECT_DIR)/$(APP_ICON).o
ASM_FILES     := $(SOURCES:%.cpp=$(ASSEMBLY_DIR)/%.s)
DEPENDENCIES  := $(OBJECTS:.o=.d)

##############################################################
all: $(TARGET)
assembly: $(ASM_FILES)
##############################################################

##############################################################
$(APP_ICON).ico: $(APP_ICON).png
	@echo Converting PNG to ICO
	@magick $(APP_ICON).png -define icon:auto-resize=256,128,64,48,32,16 $(APP_ICON).ico

$(OBJECT_DIR)/$(APP_ICON).o: $(APP_ICON).rc $(APP_ICON).ico | $(OBJECT_DIR)
	@echo Compiling $<...
	@windres $< -O coff -o $@
##############################################################

##############################################################
MKDIR = if not exist $1 mkdir $1
$(OBJECT_DIR) $(ASSEMBLY_DIR) $(BINARY_DIR):
	@$(call MKDIR,$(subst /,\,$@))
##############################################################

##############################################################
$(FOCUS_LIB):
	@if not exist "$(subst /,\,$(FOCUS_LIB))" (echo Focus library not found: $(FOCUS_LIB) & echo Build and install C:/Focus first: & echo   cd C:/Focus & echo   mingw32-make & echo   mingw32-make install & exit /b 1)

##############################################################
$(TARGET): $(PCH).gch $(OBJECTS) $(FOCUS_LIB) | $(BINARY_DIR)
	@echo Linking...
	@$(COMPILER) $(OBJECTS) -o $@ $(LDFLAGS) $(LDLIBS)

$(PCH).gch: $(PCH)
	@echo Generating precompiled header...
	@$(COMPILER) $(CXXFLAGS) -x c++-header $< -o $@

$(OBJECT_DIR)/%.o: $(SOURCE_DIR)/%.cpp $(PCH).gch | $(OBJECT_DIR)
	@echo Compiling $<...
	@$(COMPILER) $(CXXFLAGS) -include $(PCH) -c $< -o $@ -MMD -MP
##############################################################

##############################################################
$(ASSEMBLY_DIR)/%.s: $(SOURCE_DIR)/%.cpp $(PCH).gch | $(ASSEMBLY_DIR)
	@echo Generating assembly for $<...
	@$(COMPILER) $(CXXFLAGS) -include $(PCH) -S $< -o $@
##############################################################

##############################################################
-include $(DEPENDENCIES)
##############################################################

.PHONY: clean

clean:
	@echo Cleaning up...
	@if exist $(subst /,\,$(OBJECT_DIR)) rmdir /s /q $(subst /,\,$(OBJECT_DIR))
	@if exist $(subst /,\,$(ASSEMBLY_DIR)) rmdir /s /q $(subst /,\,$(ASSEMBLY_DIR))
	@if exist $(subst /,\,$(RELEASE_DIR)) rmdir /s /q $(subst /,\,$(RELEASE_DIR))
	@if exist $(subst /,\,$(INCLUDE_DIR))\pch.h.gch del /f /q $(subst /,\,$(INCLUDE_DIR))\pch.h.gch
	@if exist $(subst /,\,$(BINARY_DIR))\$(APP_NAME).exe del /f /q $(subst /,\,$(BINARY_DIR))\$(APP_NAME).exe
	@if exist $(APP_ICON).ico del /f /q $(APP_ICON).ico

.PHONY: release
release:
	@$(MAKE) --no-print-directory clean
	@$(MAKE) --no-print-directory all
	@mkdir $(subst /,\,$(RELEASE_DIR))
	@copy /Y $(subst /,\,$(TARGET).exe) $(subst /,\,$(RELEASE_DIR)) > nul
	@echo Copying Shaders...
	@xcopy /E /I /Y $(SHADER_DIR) $(subst /,\,$(RELEASE_DIR))\$(SHADER_DIR) > nul
	@echo Copying Map...
	@xcopy /S /I /Y $(MAP_DIR)\*.png $(subst /,\,$(RELEASE_DIR))\$(MAP_DIR)\ > nul
	@powershell -NoProfile -ExecutionPolicy Bypass -File ReleaseDLLs.ps1 \
				-ReleaseDir "$(subst /,\,$(RELEASE_DIR))" -AppName "$(APP_NAME)"