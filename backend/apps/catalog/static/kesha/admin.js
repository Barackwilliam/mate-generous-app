/* Kesha la Usiku admin: night mode first, and an app-style tab bar on phones. */
(function () {
  // Night mode is the default look (the app is night-themed). The sun/moon
  // switch in the account menu still lets each person choose.
  // Unfold saves "auto" on the first visit, so a one-time marker switches
  // everyone to night once; after that their own choice is kept.
  function goDark() {
    var root = document.documentElement;
    root.classList.add("dark");
    var data = root._x_dataStack && root._x_dataStack[0];
    if (data && "adminTheme" in data) data.adminTheme = "dark";
  }
  try {
    if (!localStorage.getItem("kd_night_v1")) {
      localStorage.setItem("_x_adminTheme", '"dark"');
      localStorage.setItem("kd_night_v1", "1");
      goDark();
      document.addEventListener("alpine:initialized", goDark);
    }
  } catch (e) { /* private mode: Unfold falls back to the phone's setting */ }

  var TABS = [
    { href: "/admin/", icon: "space_dashboard", label: "Mwanzo", exact: true },
    { href: "/admin/catalog/content/", icon: "article", label: "Jumbe" },
    { href: "/admin/catalog/content/add/", icon: "add", label: "Ongeza", primary: true },
    { href: "/admin/catalog/content/upload-audio/", icon: "mic", label: "Audio" },
    { menu: true, icon: "menu", label: "Menyu" },
  ];

  function active(tab, path) {
    if (!tab.href) return false;
    if (tab.exact) return path === tab.href;
    if (tab.href === "/admin/catalog/content/") {
      return path.indexOf(tab.href) === 0 && path.indexOf("/add/") < 0 && path.indexOf("upload-audio") < 0;
    }
    return path.indexOf(tab.href) === 0;
  }

  function build() {
    var body = document.body;
    if (!body || body.classList.contains("login") || body.classList.contains("popup") || document.querySelector(".kd-tabbar")) return;
    if (!document.getElementById("nav-sidebar")) return; // only inside the signed-in admin
    var path = window.location.pathname;
    var bar = document.createElement("nav");
    bar.className = "kd-tabbar";
    bar.setAttribute("aria-label", "Urambazaji");
    TABS.forEach(function (t) {
      var el = document.createElement(t.menu ? "button" : "a");
      el.className = "kd-tab" + (t.primary ? " kd-tab-primary" : "") + (active(t, path) ? " is-active" : "");
      if (t.menu) {
        el.type = "button";
        el.addEventListener("click", function () {
          var pill = document.querySelector("div.fixed.bottom-0.rounded-full");
          if (pill) pill.click();
        });
      } else {
        el.href = t.href;
      }
      el.innerHTML = '<span class="material-symbols-outlined" aria-hidden="true">' + t.icon + "</span><span>" + t.label + "</span>";
      bar.appendChild(el);
    });
    body.appendChild(bar);
    body.classList.add("kd-has-tabbar");
  }

  function brand() {
    // The sidebar's top row is empty in Unfold: put the cross icon and the name there.
    var top = document.querySelector("#nav-sidebar .font-semibold.h-10");
    if (top && !top.textContent.trim()) {
      top.innerHTML = '<a class="kd-brand" href="/admin/"><i aria-hidden="true"></i><b>KESHA LA USIKU</b></a>';
    }
    // The night-mode switch: show a half circle, never a moon.
    document.querySelectorAll('[x-data="{ openTheme: false }"] .material-symbols-outlined').forEach(function (el) {
      if (el.querySelector("[x-text]")) el.parentNode.classList.add("kd-theme-ico");
      else if (el.textContent.trim() === "dark_mode") el.textContent = "contrast";
    });
  }

  function start() { build(); brand(); }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", start);
  else start();
})();

// "Mipangilio ya ziada": fieldsets with the "collapse" class start folded and open on a tap
// (Unfold has no collapsible fieldsets). They stay open when a field inside has an error.
document.addEventListener("DOMContentLoaded", function () {
  document.querySelectorAll("fieldset.collapse").forEach(function (set) {
    var title = set.querySelector("h2");
    var body = set.querySelector(".aligned");
    if (!title || !body) return;
    title.classList.add("ks-fold");
    title.setAttribute("role", "button");
    title.setAttribute("tabindex", "0");
    var open = !!set.querySelector(".errorlist, .errors");
    var show = function () {
      body.style.display = open ? "" : "none";
      title.classList.toggle("ks-open", open);
    };
    var toggle = function () { open = !open; show(); };
    title.addEventListener("click", toggle);
    title.addEventListener("keydown", function (e) { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); toggle(); } });
    show();
  });
});
