// What the page of a project on scaly.io does without being asked: say which
// system the reader sits at, so that an install line is that system's;
// copy a line; and show a link only where what it leads to is there.
// (The same file in both directories.)
(function () {
  // The system (the same test as the start page's): Windows gets the
  // PowerShell line, macOS and Linux the POSIX one. A phone, or a platform
  // that is not recognised: both lines stay.
  var ua = navigator.userAgent || '';
  var platform = (navigator.userAgentData && navigator.userAgentData.platform) || navigator.platform || '';
  var os = null;
  if (/Android|iPhone|iPad|iPod/i.test(ua)) os = null;
  else if (/Win/i.test(platform) || /Windows/i.test(ua)) os = 'Windows';
  else if (/Mac/i.test(platform)) os = 'macOS';
  else if (/Linux|X11|CrOS/i.test(platform + ' ' + ua)) os = 'Linux';
  var root = document.documentElement;
  if (os) root.classList.add(os === 'Windows' ? 'os-windows' : 'os-posix');

  function each(selector, f) { Array.prototype.forEach.call(document.querySelectorAll(selector), f); }

  function ready() {
    if (os) {
      // the line of this system under its own name; with all lines shown,
      // under the name of both it serves
      var named = function (all) {
        each('[data-os-name]', function (e) {
          if (!e.hasAttribute('data-both')) e.setAttribute('data-both', e.textContent);
          e.textContent = all || os === 'Windows' ? e.getAttribute('data-both') : os;
        });
      };
      named(false);
      // one click shows the lines of every system, all over the page
      each('.other-systems', function (button) {
        var label = button.textContent;
        button.setAttribute('aria-expanded', 'false');
        button.addEventListener('click', function () {
          var all = root.classList.toggle('all-systems');
          each('.other-systems', function (b) {
            b.textContent = all ? 'Only ' + os : label;
            b.setAttribute('aria-expanded', String(all));
          });
          named(all);
        });
      });
    }

    // a button that copies the line beside it
    each('.copy-btn', function (button) {
      var label = button.getAttribute('aria-label') || 'Copy';
      button.addEventListener('click', function () {
        var text = button.getAttribute('data-copy');
        var done = function () {
          button.classList.add('copied');
          button.setAttribute('aria-label', 'Copied');
          setTimeout(function () { button.classList.remove('copied'); button.setAttribute('aria-label', label); }, 1500);
        };
        if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(done, function () { fallback(text); done(); });
        else { fallback(text); done(); }
      });
    });

    // <a href="..." data-prefer="...">: led to the preferred address where
    // a HEAD request finds it -- a page of this site in the place of one
    // elsewhere
    each('a[data-prefer]', function (e) {
      var address = e.getAttribute('data-prefer');
      fetch(address, { method: 'HEAD' }).then(function (answer) { if (answer.ok) e.setAttribute('href', address); }, function () { });
    });

    // <a data-if-there hidden href="...">: shown where a HEAD request finds it
    each('[data-if-there]', function (e) {
      var address = e.getAttribute('data-if-there') || e.getAttribute('href');
      fetch(address, { method: 'HEAD' }).then(function (answer) { if (answer.ok) e.hidden = false; }, function () { });
    });
  }

  function fallback(text) {
    var area = document.createElement('textarea');
    area.value = text;
    area.style.position = 'fixed';
    area.style.opacity = '0';
    document.body.appendChild(area);
    area.focus();
    area.select();
    try { document.execCommand('copy'); } catch (e) { }
    document.body.removeChild(area);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', ready);
  else ready();
})();
