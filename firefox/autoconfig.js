// Firefox autoconfig: floating toolbar toggle + domain-only address bar.
// The first line must stay a comment; Firefox requires it for autoconfig.
//
// Loaded from the NixOS/home-manager `programs.firefox.autoConfig` option (see
// README.md). It runs once per browser window, in the chrome process, with
// `general.config.sandbox_enabled = false`.

(function () {
  const PREF_NAME = "userChrome.autohide.alwaysVisible";
  const ALWAYS_VISIBLE_ATTRIBUTE = "data-toolbar-always-visible";

  const KEY_ID = "key_toggle_toolbar_autohide";
  const COMMAND_ID = "cmd_toggle_toolbar_autohide";
  const COMMANDSET_ID = "toolbarToggleCommandSet";

  let Services;

  // ---------------------------------------------------------------
  // Error reporting
  // ---------------------------------------------------------------

  function reportError(context, error) {
    console.error(
      "[FirefoxCustomization] " + context + ": " + (error.stack || error),
    );
  }

  // Autoconfig exposes Services on some versions only; importESModule is the
  // documented fallback.
  function getServices() {
    if (globalThis.Services) {
      return globalThis.Services;
    }

    return ChromeUtils.importESModule(
      "resource://gre/modules/Services.sys.mjs",
    ).Services;
  }

  function eachBrowserWindow(callback) {
    const windows = Services.wm.getEnumerator("navigator:browser");

    while (windows.hasMoreElements()) {
      callback(windows.getNext());
    }
  }

  // ---------------------------------------------------------------
  // Toolbar visibility mode
  // ---------------------------------------------------------------

  function getCurrentMode() {
    return Services.prefs.getBoolPref(PREF_NAME, false);
  }

  function applyToolbarMode(win, alwaysVisible) {
    const mainWindow = win.document.getElementById("main-window");

    if (mainWindow) {
      mainWindow.toggleAttribute(ALWAYS_VISIBLE_ATTRIBUTE, alwaysVisible);
    }
  }

  function setToolbarMode(alwaysVisible) {
    Services.prefs.setBoolPref(PREF_NAME, alwaysVisible);
    eachBrowserWindow((win) => applyToolbarMode(win, alwaysVisible));
  }

  // ---------------------------------------------------------------
  // Safari-style domain-only display
  // ---------------------------------------------------------------

  function hostFor(uri) {
    try {
      if (!uri || !["http", "https"].includes(uri.scheme)) {
        return "";
      }

      const host = uri.displayHostPort || uri.hostPort || "";
      return host.replace(/^www\./i, "");
    } catch (error) {
      return "";
    }
  }

  function installDomainOnlyDisplay(win) {
    try {
      if (!win || win.closed || win.__ffDomainOnlyInstalled) {
        return;
      }

      const doc = win.document;
      const urlbar = doc.getElementById("urlbar");
      const input = doc.getElementById("urlbar-input") || win.gURLBar?.inputField;

      if (!urlbar || !input || !input.parentNode) {
        throw new Error("urlbar elements not found");
      }

      const box = input.parentNode;
      box.style.position = "relative";

      const label = doc.createElementNS(
        "http://www.w3.org/1999/xhtml",
        "span",
      );

      label.id = "ff-domain-display";
      label.setAttribute("aria-hidden", "true");
      box.appendChild(label);

      function update() {
        const host = hostFor(win.gBrowser.selectedBrowser?.currentURI);

        label.textContent = host;
        label.title = host;
        urlbar.toggleAttribute("data-ff-domain-only", !!host);
      }

      const progressListener = {
        onLocationChange(browser, webProgress) {
          if (browser !== win.gBrowser.selectedBrowser) {
            return;
          }

          if (webProgress && !webProgress.isTopLevel) {
            return;
          }

          update();
        },
      };

      win.gBrowser.addTabsProgressListener(progressListener);
      win.gBrowser.tabContainer.addEventListener("TabSelect", update);
      update();

      win.addEventListener(
        "unload",
        () => {
          try {
            win.gBrowser.removeTabsProgressListener(progressListener);
            win.gBrowser.tabContainer.removeEventListener("TabSelect", update);
          } catch (error) {
            // Window teardown: nothing useful left to clean up.
          }
        },
        { once: true },
      );

      win.__ffDomainOnlyInstalled = true;
    } catch (error) {
      reportError("DOMAIN DISPLAY ERROR", error);
    }
  }

  // ---------------------------------------------------------------
  // Keyboard shortcut
  // ---------------------------------------------------------------

  function installToolbarToggle(win) {
    try {
      if (!win || win.closed) {
        return;
      }

      installDomainOnlyDisplay(win);

      const doc = win.document;
      const mainWindow = doc.getElementById("main-window");

      if (!mainWindow) {
        throw new Error("Firefox main window not found");
      }

      if (doc.getElementById(KEY_ID)) {
        return;
      }

      const keyset = doc.getElementById("mainKeyset");

      if (!keyset) {
        throw new Error("Firefox mainKeyset not found");
      }

      applyToolbarMode(win, getCurrentMode());

      let commandset = doc.getElementById(COMMANDSET_ID);

      if (!commandset) {
        commandset = doc.createXULElement("commandset");
        commandset.id = COMMANDSET_ID;
        doc.documentElement.appendChild(commandset);
      }

      const command = doc.createXULElement("command");
      command.id = COMMAND_ID;
      command.addEventListener("command", () => {
        setToolbarMode(!getCurrentMode());
      });
      commandset.appendChild(command);

      const key = doc.createXULElement("key");
      key.id = KEY_ID;
      key.setAttribute("key", "y");
      key.setAttribute("modifiers", "accel,alt,shift");
      key.setAttribute("command", COMMAND_ID);
      keyset.appendChild(key);

      // Re-append the keyset so Firefox re-registers the new key.
      if (keyset.parentNode) {
        keyset.parentNode.appendChild(keyset);
      }
    } catch (error) {
      reportError("SHORTCUT INSTALL ERROR", error);
    }
  }

  // ---------------------------------------------------------------
  // Startup
  // ---------------------------------------------------------------

  try {
    Services = getServices();

    if (!Services || !Services.wm || !Services.prefs || !Services.obs) {
      throw new Error("Firefox Services API unavailable");
    }

    Services.obs.addObserver(
      {
        observe(subject, topic) {
          if (topic === "browser-delayed-startup-finished") {
            installToolbarToggle(subject);
          }
        },
      },
      "browser-delayed-startup-finished",
    );

    eachBrowserWindow(installToolbarToggle);
  } catch (error) {
    reportError("FATAL ERROR", error);
  }
})();
