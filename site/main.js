// Fills the download section from downloads.json, and opens screenshots in a lightbox.

(function () {
  "use strict";

  // Downloads -----------------------------------------------------------------
  var box = document.querySelector("[data-downloads]");
  var note = document.querySelector("[data-downloads-note]");

  function el(tag, cls, text) {
    var n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text) n.textContent = text;
    return n;
  }

  function guessPlatform() {
    var ua = (navigator.userAgentData && navigator.userAgentData.platform) || navigator.platform || navigator.userAgent || "";
    ua = ua.toLowerCase();
    if (ua.indexOf("win") !== -1) return "windows";
    if (ua.indexOf("mac") !== -1) return "macos";
    if (ua.indexOf("linux") !== -1) return "linux";
    return "";
  }

  function safeUrl(u) {
    try {
      var url = new URL(u, location.href);
      return url.protocol === "https:" || url.protocol === "http:" ? url.href : "";
    } catch (e) {
      return "";
    }
  }

  function render(data) {
    var items = (data && data.downloads) || [];
    if (!items.length) return;
    var mine = guessPlatform();
    box.textContent = "";
    items.forEach(function (d) {
      var card = el("div", "dl-card");
      if (d.platform === mine) card.classList.add("is-primary");
      card.appendChild(el("h3", "", d.label || d.platform));
      var meta = [d.version, d.size, d.note].filter(Boolean).join(" · ");
      card.appendChild(el("p", "dl-meta", meta || "Desktop app"));
      var href = data.released !== false && d.url ? safeUrl(d.url) : "";
      if (href) {
        var a = el("a", "btn", d.platform === mine ? "Download for your PC" : "Download");
        a.href = href;
        a.rel = "noopener";
        card.appendChild(a);
      } else {
        var s = el("span", "btn btn-disabled", "Coming soon");
        s.setAttribute("aria-disabled", "true");
        card.appendChild(s);
      }
      box.appendChild(card);
    });
    if (data.note && note) {
      note.textContent = data.note + " ";
      var all = data.released !== false && data.all_releases ? safeUrl(data.all_releases) : "";
      if (all) {
        var link = el("a", "", "Every release and its notes");
        link.href = all;
        link.rel = "noopener";
        note.appendChild(link);
      }
    }
  }

  if (box && window.fetch) {
    fetch("downloads.json", { cache: "no-cache" })
      .then(function (r) { return r.ok ? r.json() : null; })
      .then(render)
      .catch(function () { /* keep the fallback in the HTML */ });
  }

  // Lightbox ------------------------------------------------------------------
  var dialog = document.querySelector("[data-lightbox]");
  var gallery = document.querySelector("[data-gallery]");
  if (dialog && gallery && typeof dialog.showModal === "function") {
    var big = dialog.querySelector("img");
    gallery.addEventListener("click", function (e) {
      var link = e.target.closest("a");
      if (!link) return;
      e.preventDefault();
      var thumb = link.querySelector("img");
      big.src = link.href;
      big.alt = thumb ? thumb.alt : "";
      dialog.showModal();
    });
    dialog.addEventListener("click", function (e) {
      if (e.target === dialog) dialog.close();
    });
  }
})();
