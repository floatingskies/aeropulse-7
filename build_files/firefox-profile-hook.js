// Aeropulse 7: Geckium profile bootstrap.
//
// Geckium's interface lives inside the Firefox profile (chrome/ and
// chrThemes/), but profiles are created on first launch, long after this image
// was built. The files ship next to Firefox in geckium-profile/ and are copied
// into the profile here, before Geckium's own startup code goes looking for
// them. A version stamp decides when to refresh, so an unchanged image costs a
// stat() and an unchanged profile is never rewritten.
(function () {
  try {
    const dirsvc = Cc["@mozilla.org/file/directory_service;1"].getService(
      Ci.nsIProperties
    );
    const profD = dirsvc.get("ProfD", Ci.nsIFile);
    const source = dirsvc.get("GreD", Ci.nsIFile);
    source.append("geckium-profile");

    const shippedStamp = source.clone();
    shippedStamp.append("chrome");
    shippedStamp.append("version.json");
    if (!shippedStamp.exists()) {
      return;
    }

    const installedStamp = profD.clone();
    installedStamp.append("chrome");
    installedStamp.append("version.json");
    if (
      installedStamp.exists() &&
      installedStamp.lastModifiedTime >= shippedStamp.lastModifiedTime
    ) {
      return;
    }

    function copyTree(src, dst) {
      if (src.isDirectory()) {
        if (!dst.exists()) {
          dst.create(Ci.nsIFile.DIRECTORY_TYPE, 0o755);
        }
        const entries = src.directoryEntries;
        while (entries.hasMoreElements()) {
          const item = entries.getNext().QueryInterface(Ci.nsIFile);
          const target = dst.clone();
          target.append(item.leafName);
          copyTree(item, target);
        }
        return;
      }
      try {
        if (dst.exists()) {
          dst.remove(false);
        }
        src.copyTo(dst.parent, dst.leafName);
      } catch (e) {}
    }

    function copyInto(name) {
      const src = source.clone();
      src.append(name);
      if (!src.exists()) {
        return;
      }
      const dst = profD.clone();
      dst.append(name);
      copyTree(src, dst);
    }

    copyInto("chrome");
    copyInto("chrThemes");
  } catch (e) {
    // A broken theme must never keep the browser from starting.
  }
})();
