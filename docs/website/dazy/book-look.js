// The way back from a book to its pages on the portal: two entries before
// those of the line that says where a page stands -- scaly.io, and the
// name of what the book is about, which is the directory the book lies in.
// (docs/books.sh names this file to the stylesheets that write the pages.)
(function () {
  var list = document.querySelector('nav.trail ol');
  if (!list) return;
  var parts = location.pathname.split('/');
  var name = parts[parts.length - 3] || '';
  if (name !== 'dazy' && name !== 'dazzle') return;
  function entry(text, address) {
    var item = document.createElement('li'), link = document.createElement('a');
    link.href = address;
    link.textContent = text;
    item.className = 'portal';
    item.appendChild(link);
    return item;
  }
  list.insertBefore(entry(name, '../'), list.firstChild);
  list.insertBefore(entry('scaly.io', '../../'), list.firstChild);
})();
