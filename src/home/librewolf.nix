# LibreWolf on every machine: the rice (look, keyboard and website fixes) from
# the firefox-rice flake, plus personal preferences.
#
# Each machine sets `programs.firefox-rice.profile`, since profile directory
# names are random. See docs/features/librewolf.md.
{ inputs, ... }:

{
  imports = [ inputs.firefox-rice.homeModules.default ];

  programs.firefox-rice.enable = true;

  # Defaults, not locks: a value changed in the browser is kept, and wins over
  # these. Settings the rice depends on belong in the firefox-rice repo.
  programs.librewolf.settings = {
    # Browsing
    "general.autoScroll" = true;
    "findbar.highlightAll" = true;
    "accessibility.typeaheadfind.flashBar" = 0;
    "browser.download.useDownloadDir" = true; # save without asking where
    "browser.search.suggest.enabled" = true;
    "browser.ml.enable" = true; # local ML features, such as link previews
    "media.eme.enabled" = true; # DRM video

    # Interface
    "browser.settings-redesign.enabled" = false; # classic about:preferences
    "browser.bookmarks.showMobileBookmarks" = false;

    # Sync, which LibreWolf turns off
    "identity.fxaccounts.enabled" = true;

    # Tracking protection: strict, with the lighter fingerprinting protection
    # instead of RFP
    "browser.contentblocking.category" = "strict";
    "privacy.resistFingerprinting" = false;
    "privacy.fingerprintingProtection" = true;
    "privacy.globalprivacycontrol.enabled" = false;
    "dom.security.https_only_mode" = false;

    # History: LibreWolf clears data on shutdown by default, which would drop
    # cookies and the session. The clearOnShutdown entries are what would be
    # cleared if that were turned on; clearHistory is the dialog's checkboxes.
    "privacy.history.custom" = true;
    "privacy.sanitize.sanitizeOnShutdown" = false;
    "privacy.clearOnShutdown_v2.browsingHistoryAndDownloads" = true;
    "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = true;
    "privacy.clearHistory.cache" = false;
    "privacy.clearHistory.cookiesAndStorage" = false;
    "browser.formfill.enable" = true;

    # Passwords: 1Password generates them
    "signon.autofillForms" = true;
    "signon.generation.enabled" = false;
    "signon.management.page.breach-alerts.enabled" = false;
  };
}
