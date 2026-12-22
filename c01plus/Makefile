PREFIX ?= /usr/local
SYSCONFDIR ?= /etc

.PHONY: install

install:
	install -Dm755 -t $(DESTDIR)$(PREFIX)/bin bin/*
	install -Dm755 -t $(DESTDIR)$(PREFIX)/share/sxmo/default_hooks share/sxmo/default_hooks/*
	install -Dm644 -t $(DESTDIR)$(PREFIX)/share/sxmo/appcfg share/sxmo/appcfg/*
	install -Dm644 -t $(DESTDIR)$(PREFIX)/share/conky share/conky/*
	install -Dm644 -t $(DESTDIR)$(SYSCONFDIR)/superd/services etc/superd/services/*
	ln -sf /dev/null $(DESTDIR)$(SYSCONFDIR)/superd/services/sxmo_conky.service
	install -d $(DESTDIR)$(SYSCONFDIR)/udev/rules.d
	ln -sf /usr/share/sxmo/udev/90-sxmo.rules $(DESTDIR)$(SYSCONFDIR)/udev/rules.d/90-sxmo.rules
