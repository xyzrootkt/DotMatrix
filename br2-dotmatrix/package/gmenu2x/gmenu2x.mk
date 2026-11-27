GMENU2X_VERSION = master
GMENU2X_SITE = https://github.com/pingflood/gmenu2x.git
GMENU2X_SITE_METHOD = git
GMENU2X_LICENSE = GPL-2.0
GMENU2X_DEPENDENCIES = sdl sdl_ttf sdl_image libpng freetype

define GMENU2X_BUILD_CMDS
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) \
		CXX="$(TARGET_CXX)" \
		CXXFLAGS="$(TARGET_CXXFLAGS) -I$(STAGING_DIR)/usr/include/SDL -DTARGET_LINUX -DHW_640x480" \
		LDFLAGS="$(TARGET_LDFLAGS) -lSDL -lSDL_ttf -lSDL_image -lfreetype -lpng -lz"
endef

define GMENU2X_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/objs/linux/gmenu2x $(TARGET_DIR)/usr/bin/gmenu2x
	mkdir -p $(TARGET_DIR)/usr/share/gmenu2x
	cp -r $(@D)/assets/* $(TARGET_DIR)/usr/share/gmenu2x/
endef

$(eval $(generic-package))
