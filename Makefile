PREFIX ?= $(HOME)/.local
bindir = $(DESTDIR)$(PREFIX)/bin
appdir = $(DESTDIR)$(PREFIX)/share/applications

# The installed launcher gets the absolute path (quoted, in case it has spaces):
# the desktop menu does not always have ~/.local/bin in its PATH.
install:
	install -Dm755 p12view "$(bindir)/p12view"
	sed 's|^Exec=p12view|Exec="$(PREFIX)/bin/p12view"|' p12view.desktop | install -Dm644 /dev/stdin "$(appdir)/p12view.desktop"
	-update-desktop-database "$(appdir)"

uninstall:
	rm -f "$(bindir)/p12view" "$(appdir)/p12view.desktop"
	-update-desktop-database "$(appdir)"

test:
	bash test.sh

.PHONY: install uninstall test
