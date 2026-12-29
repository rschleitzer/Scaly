// The way back from a book to its pages on the portal: two entries before
// those of the line that says where a page stands -- scaly.io, and the
// name of what the book is about, which is the directory the book
// directory lies in. A page lies in <name>/book/, or, for a language other
// than the first, in <name>/book/<language>/.
// (docs/books.sh names this file to the stylesheets that write the pages.)
(function () {
  var list = document.querySelector('nav.trail ol');
  if (!list) return;
  var parts = location.pathname.split('/');
  var at = parts.lastIndexOf('book');
  var below = parts.length - 2 - at;
  if (at < 1 || below < 0 || below > 1) return;
  var name = parts[at - 1];
  if (!name) return;
  var up = below ? '../../' : '../';
  function entry(text, address) {
    var item = document.createElement('li'), link = document.createElement('a');
    link.href = address;
    link.textContent = text;
    item.className = 'portal';
    item.appendChild(link);
    return item;
  }
  list.insertBefore(entry(name, up), list.firstChild);
  list.insertBefore(entry('scaly.io', up + '../'), list.firstChild);
})();
