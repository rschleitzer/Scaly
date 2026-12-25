// <![CDATA[
/*
   dazy-search.js -- the box at the head of the HTML pages the dazy
   stylesheets for DocBook write (html.dsl): what is typed is looked for
   among the entries of the index, and what is found is shown at once.

   A page is written with a link to the index in the place of the box,
   and that is what a reader without scripts has. This script makes the
   box of it. What it looks through is a file of its own beside the pages
   (the page names it: data-source), a script that sets one variable,
   read when the box is first used -- a page read from a disk may load a
   script and may fetch nothing.

   What is typed is compared the way the index is filed: no capitals, a
   letter with a mark as the plain one, the signs before a term passed
   over -- so that -t finds -t, and show finds %show-indexterms%. An
   entry whose word BEGINS with what was typed stands first, then one
   in which a word begins with it -- of the entry or of a line under
   it --, then one that has it anywhere. Under the entries of the index
   stand the titles of chapters and sections found the same way.

   Keys: a slash anywhere on the page goes to the box; the arrows go
   through what was found, Enter goes there, Escape closes. The box is a
   combobox with a list, as a screen reader knows one.

   No library, nothing from a network. This file is taken into the
   stylesheet as an entity, inside a string: it holds no quotation mark
   and no backslash, and it is ASCII. The comment at its head and the
   one at its foot open and close a marked section for the stylesheet.

   Copyright (c) 2026 Ralf Schleitzer. MIT: the text is the file LICENSE
   of the outfit.
*/
(function (root) {
  'use strict';

  // ------------------------------------------------------- comparing

  // What compares texts as the index files them: made of the letters
  // that share a place and of the signs a term is filed without.
  function Folding(letters, signs) {
    var map = {};
    var i, k, group;
    for (i = 0; i < letters.length; i += 1) {
      group = letters[i];
      for (k = 0; k < group.length; k += 1) { map[group.charAt(k)] = group.charAt(0); }
    }
    this.map = map;
    this.signs = signs;
  }

  // A text as it is compared: character for character, so a place in it
  // is the same place in the text.
  Folding.prototype.fold = function (text) {
    var out = '';
    var i, c, small;
    for (i = 0; i < text.length; i += 1) {
      c = text.charAt(i);
      if (Object.prototype.hasOwnProperty.call(this.map, c)) {
        out += this.map[c];
      } else {
        small = c.toLowerCase();
        out += small.length === 1 ? small : c;
      }
    }
    return out;
  };

  Folding.prototype.sign = function (c) {
    return c === ' ' || this.signs.indexOf(c) >= 0;
  };

  // Where the letters of a folded text begin: behind the signs before
  // them.
  Folding.prototype.front = function (folded) {
    var i = 0;
    while (i < folded.length && this.sign(folded.charAt(i))) { i += 1; }
    return i;
  };

  // Where what was typed is found in a text, and how well: 0 at its
  // beginning (signs before it passed over where bare), 1 at the
  // beginning of a word, 2 anywhere. null where it is not in it.
  Folding.prototype.find = function (folded, typed, bare) {
    var front = bare ? this.front(folded) : 0;
    var at, from;
    if (folded.indexOf(typed, front) === front) { return { rank: 0, at: front }; }
    from = 0;
    at = folded.indexOf(typed, from);
    while (at >= 0) {
      if (at === 0 || this.sign(folded.charAt(at - 1))) { return { rank: 1, at: at }; }
      from = at + 1;
      at = folded.indexOf(typed, from);
    }
    at = folded.indexOf(typed);
    return at >= 0 ? { rank: 2, at: at } : null;
  };

  // ------------------------------------------------------- searching

  // What a file of the index says, ready to be searched.
  function Index(data) {
    this.data = data;
    this.folding = new Folding(data.letters || [], data.signs || '');
    this.entries = data.entries || [];
    this.titles = data.titles || [];
    this.folded = null;
    this.titled = null;
    // what marks a text up: for each kind the element and its class
    this.kinds = (data.kinds || '').split(' ').map(function (kind) {
      var dot = kind.indexOf('.');
      return dot < 0 ? ['span', kind] : [kind.slice(0, dot), kind.slice(dot + 1)];
    });
  }

  Index.prototype.prepare = function () {
    var folding = this.folding;
    function line(entry) {
      var under = [];
      var i;
      for (i = 0; i < entry[4].length; i += 1) { under.push(line(entry[4][i])); }
      return { text: folding.fold(entry[0]), under: under };
    }
    var i;
    if (this.folded) { return; }
    this.folded = [];
    for (i = 0; i < this.entries.length; i += 1) { this.folded.push(line(this.entries[i])); }
    this.titled = [];
    for (i = 0; i < this.titles.length; i += 1) { this.titled.push(folding.fold(this.titles[i][1])); }
  };

  // The best place what was typed has in the lines under an entry.
  function under(folding, lines, typed, bare) {
    var best = null;
    var i, found, deeper;
    for (i = 0; i < lines.length; i += 1) {
      found = folding.find(lines[i].text, typed, bare);
      if (found && (best === null || found.rank < best)) { best = found.rank; }
      deeper = under(folding, lines[i].under, typed, bare);
      if (deeper !== null && (best === null || deeper < best)) { best = deeper; }
    }
    return best;
  }

  // The entries and the titles that have what was typed, the best first,
  // those that are equally good in the order of the index:
  //   { typed, entries: [{ entry, number, rank, at }], titles: [{ title, at }] }
  // An entry found only in a line under it has at -1.
  Index.prototype.search = function (text) {
    var folding = this.folding;
    var typed = folding.fold(text).trim();
    var front = folding.front(typed);
    var bare = typed.slice(front);
    var out = { typed: typed, entries: [], titles: [] };
    var self = this;
    function entries(what, passing) {
      var found = [];
      var i, own, below, rank;
      for (i = 0; i < self.folded.length; i += 1) {
        own = folding.find(self.folded[i].text, what, passing);
        below = under(folding, self.folded[i].under, what, passing);
        if (own || below !== null) {
          // (a line under an entry that begins with it, or has a word
          // that does, makes the entry one of the second kind)
          rank = own ? own.rank : 3;
          if (below !== null && (below > 1 ? 2 : 1) < rank) { rank = below > 1 ? 2 : 1; }
          found.push({ entry: self.entries[i], number: i + 1, rank: rank, at: own ? own.at : -1, length: what.length });
        }
      }
      return found;
    }
    function titles(what, passing) {
      var found = [];
      var i, own;
      for (i = 0; i < self.titled.length; i += 1) {
        own = folding.find(self.titled[i], what, passing);
        if (own) { found.push({ title: self.titles[i], rank: own.rank, at: own.at, length: what.length, order: i }); }
      }
      return found;
    }
    function ranked(a, b) {
      return a.rank !== b.rank ? a.rank - b.rank : (a.number || a.order || 0) - (b.number || b.order || 0);
    }
    if (typed === '') { return out; }
    this.prepare();
    // as it was typed, signs and all; and where that finds nothing, by
    // its letters alone
    out.entries = entries(typed, front === 0);
    out.titles = titles(typed, front === 0);
    if (out.entries.length === 0 && out.titles.length === 0 && front > 0 && bare !== '') {
      out.typed = bare;
      out.entries = entries(bare, true);
      out.titles = titles(bare, true);
    }
    out.entries.sort(ranked);
    out.titles.sort(ranked);
    return out;
  };

  // The entry a see refers to: the one whose word reads so. null where
  // the index has none.
  // A text cut where what was typed begins and ends in it and where its
  // marks do: pieces of { text, typed, kind, mark } -- kind a number into
  // kinds or null, mark the number of the stretch a piece belongs to.
  Index.prototype.pieces = function (text, at, length, marks) {
    var cuts = [0, text.length], out = [], i, k, from, to, kind, mark;
    var end = at >= 0 && at < text.length ? Math.min(text.length, at + length) : -1;
    marks = marks || [];
    if (end >= 0) { cuts.push(at, end); }
    for (k = 0; k + 2 < marks.length; k += 3) {
      cuts.push(Math.min(text.length, marks[k]), Math.min(text.length, marks[k + 1]));
    }
    cuts.sort(function (a, b) { return a - b; });
    for (i = 0; i + 1 < cuts.length; i += 1) {
      from = cuts[i];
      to = cuts[i + 1];
      if (from === to) { continue; }
      kind = null;
      mark = null;
      for (k = 0; k + 2 < marks.length; k += 3) {
        if (from >= marks[k] && to <= marks[k + 1]) { kind = marks[k + 2]; mark = k; break; }
      }
      out.push({ text: text.slice(from, to), typed: end >= 0 && from >= at && to <= end, kind: kind, mark: mark });
    }
    return out;
  };

  Index.prototype.entry = function (text) {
    var wanted = this.folding.fold(text);
    var i;
    this.prepare();
    for (i = 0; i < this.folded.length; i += 1) {
      if (this.folded[i].text === wanted) { return { entry: this.entries[i], number: i + 1 }; }
    }
    return null;
  };

  root.dazySearch = { Folding: Folding, Index: Index };
  if (!root.document) { return; }

  // ----------------------------------------------------------- the box

  var document = root.document;
  var holder = document.querySelector('.search[data-source]');
  if (!holder) { return; }

  var label = holder.getAttribute('data-label') || 'Search';
  var index = null;          // the Index, once its file is read
  var asked = false;         // was the file asked for?
  var options = [];          // the links found, in their order
  var active = -1;           // the one the arrows stand at
  var serial = 0;

  function element(name, attributes, text) {
    var made = document.createElement(name);
    var key;
    for (key in attributes) {
      if (Object.prototype.hasOwnProperty.call(attributes, key)) { made.setAttribute(key, attributes[key]); }
    }
    if (text !== undefined) { made.textContent = text; }
    return made;
  }

  var input = element('input', {
    type: 'text', role: 'combobox', autocomplete: 'off', spellcheck: 'false', enterkeyhint: 'go',
    'aria-autocomplete': 'list', 'aria-expanded': 'false', 'aria-controls': 'dazy-found',
    'aria-label': label, placeholder: label
  });
  var key = element('span', { 'class': 'key', 'aria-hidden': 'true' }, '/');
  var found = element('div', { 'class': 'found', id: 'dazy-found', role: 'listbox', 'aria-label': label, hidden: 'hidden' });
  var status = element('span', { 'class': 'status', role: 'status', 'aria-live': 'polite' });

  holder.textContent = '';
  holder.appendChild(input);
  holder.appendChild(key);
  holder.appendChild(found);
  holder.appendChild(status);

  function words() { return (index && index.data.words) || {}; }

  function read() {
    var script;
    if (asked) { return; }
    asked = true;
    script = element('script', { src: holder.getAttribute('data-source') });
    script.onload = function () {
      if (root.dazyIndex) {
        index = new Index(root.dazyIndex);
        show();
      }
    };
    document.head.appendChild(script);
  }

  function close() {
    found.hidden = true;
    input.setAttribute('aria-expanded', 'false');
    input.removeAttribute('aria-activedescendant');
    active = -1;
  }

  function open() {
    found.hidden = false;
    input.setAttribute('aria-expanded', 'true');
  }

  function stand(at) {
    if (active >= 0 && options[active]) { options[active].setAttribute('aria-selected', 'false'); }
    active = at;
    if (active >= 0 && options[active]) {
      options[active].setAttribute('aria-selected', 'true');
      input.setAttribute('aria-activedescendant', options[active].id);
      options[active].scrollIntoView({ block: 'nearest' });
    } else {
      input.removeAttribute('aria-activedescendant');
    }
  }

  // A text with the part that was typed marked in it, and with what the
  // document marks up in it -- an identifier, a key -- as the pages show
  // it: marks says from, to and kind of each such stretch.
  function marked(into, text, at, length, marks) {
    var pieces = index.pieces(text, at, length, marks);
    var to = into, open = null, i, piece, kind;
    for (i = 0; i < pieces.length; i += 1) {
      piece = pieces[i];
      if (piece.kind === null) {
        to = into;
      } else if (piece.mark !== open) {
        kind = index.kinds[piece.kind] || ['span', ''];
        to = element(kind[0], { 'class': kind[1] });
        into.appendChild(to);
      }
      open = piece.mark;
      to.appendChild(piece.typed ? element('mark', {}, piece.text) : document.createTextNode(piece.text));
    }
  }

  function option(into, address, classes) {
    serial += 1;
    var made = element('a', { role: 'option', id: 'dazy-option-' + serial, href: address, 'class': classes, 'aria-selected': 'false', tabindex: '-1' });
    into.appendChild(made);
    options.push(made);
    return made;
  }

  function place(into, where) {
    var books = index.data.books || [];
    var title = where[3] ? element('strong', {}, where[0]) : document.createTextNode(where[0]);
    if (typeof where[2] === 'number' && books[where[2]] !== undefined) {
      into.appendChild(element('span', { 'class': 'book' }, books[where[2]] + ': '));
    }
    into.appendChild(title);
  }

  // What a line refers to, with where that leads: the places of the
  // entry it names.
  function refers(into, list, word, depth) {
    var i, k, target, row, said;
    for (i = 0; i < list.length; i += 1) {
      target = index.entry(list[i]);
      row = element('div', { 'class': 'entry refers' + depth, role: 'presentation' });
      said = element('span', { 'class': 'refers' }, word + ' ');
      marked(said, list[i], -1, 0, target ? target.entry[5] : null);
      row.appendChild(said);
      into.appendChild(row);
      if (target) {
        for (k = 0; k < target.entry[1].length && k < 3; k += 1) {
          place(option(into, target.entry[1][k][1], 'place' + depth), target.entry[1][k]);
        }
        if (target.entry[1].length === 0 && index.data.index) {
          option(into, index.data.index[1] + target.number, 'place' + depth).textContent = list[i];
        }
      }
    }
  }

  // One line of an entry: its word, its places as links, what it refers
  // to, and the lines under it.
  function line(into, entry, level, at, length, number) {
    var depth = level === 0 ? '' : level === 1 ? ' under' : ' under deeper';
    var places = entry[1];
    var head, i, made;
    if (places.length === 1) {
      made = option(into, places[0][1], 'entry' + depth);
      marked(made, entry[0], at, length, entry[5]);
      made.appendChild(element('span', { 'class': 'where' }));
      place(made.lastChild, places[0]);
    } else {
      head = element('div', { 'class': 'entry' + depth, role: 'presentation' });
      marked(head, entry[0], at, length, entry[5]);
      into.appendChild(head);
      for (i = 0; i < places.length && i < 5; i += 1) {
        place(option(into, places[i][1], 'place' + depth), places[i]);
      }
      // (the rest of them are in the index, at the entry)
      if (places.length > 5 && index.data.index) {
        option(into, index.data.index[1] + number, 'place more' + depth).textContent =
          (places.length - 5) + ' ' + (words().more || 'more in the index');
      }
    }
    refers(into, entry[2], words().see || 'see', depth);
    refers(into, entry[3], words().seealso || 'see also', depth);
  }

  function lines(into, entries, level, typed, number) {
    var i, at;
    for (i = 0; i < entries.length; i += 1) {
      at = index.folding.fold(entries[i][0]).indexOf(typed);
      line(into, entries[i], level, at, typed.length, number);
      lines(into, entries[i][4], level + 1, typed, number);
    }
  }

  function show() {
    var text = input.value;
    var most = (index && index.data.most) || [12, 8];
    var result, group, i, hit, made, more, count;
    options = [];
    active = -1;
    found.textContent = '';
    input.removeAttribute('aria-activedescendant');
    if (!index) {
      close();
      return;
    }
    if (text.trim() === '') {
      // nothing typed yet: the way to the index itself
      if (index.data.index) {
        option(found, index.data.index[0], 'title').textContent = words().index || 'Index';
        open();
      } else {
        close();
      }
      status.textContent = '';
      return;
    }
    result = index.search(text);
    if (result.entries.length > 0) {
      group = element('div', { role: 'group', 'aria-label': words().index || 'Index' });
      group.appendChild(element('p', { 'class': 'group', role: 'presentation' }, words().index || 'Index'));
      for (i = 0; i < result.entries.length && i < most[0]; i += 1) {
        hit = result.entries[i];
        line(group, hit.entry, 0, hit.at, hit.length, hit.number);
        lines(group, hit.entry[4], 1, result.typed, hit.number);
      }
      if (result.entries.length > most[0]) {
        more = element('p', { 'class': 'more', role: 'presentation' },
          (result.entries.length - most[0]) + ' ' + (words().more || 'more in the index'));
        group.appendChild(more);
      }
      found.appendChild(group);
    }
    if (result.titles.length > 0) {
      group = element('div', { role: 'group', 'aria-label': words().titles || 'In titles' });
      group.appendChild(element('p', { 'class': 'group', role: 'presentation' }, words().titles || 'In titles'));
      for (i = 0; i < result.titles.length && i < most[1]; i += 1) {
        hit = result.titles[i];
        made = option(group, hit.title[2], 'title');
        if (typeof hit.title[3] === 'number' && (index.data.books || [])[hit.title[3]] !== undefined) {
          made.appendChild(element('span', { 'class': 'book' }, index.data.books[hit.title[3]] + ': '));
        }
        if (hit.title[0]) { made.appendChild(element('span', { 'class': 'label' }, hit.title[0])); }
        marked(made, hit.title[1], hit.at, hit.length, hit.title[4]);
      }
      found.appendChild(group);
    }
    count = result.entries.length + result.titles.length;
    if (count === 0) {
      found.appendChild(element('p', { 'class': 'none', role: 'presentation' }, words().none || 'Nothing found'));
      status.textContent = words().none || 'Nothing found';
    } else {
      status.textContent = options.length + ' ' + (words().results || 'results');
    }
    open();
  }

  function go(to) {
    if (!to) { return; }
    close();
    input.blur();
    root.location.href = to.href;
  }

  input.addEventListener('focus', function () { read(); if (index) { show(); } });
  input.addEventListener('input', function () { read(); show(); });
  input.addEventListener('keydown', function (event) {
    var name = event.key;
    if (name === 'ArrowDown' || name === 'ArrowUp') {
      event.preventDefault();
      if (found.hidden) { show(); }
      if (options.length === 0) { return; }
      if (name === 'ArrowDown') {
        stand(active + 1 >= options.length ? 0 : active + 1);
      } else {
        stand(active <= 0 ? options.length - 1 : active - 1);
      }
    } else if (name === 'Home' && !found.hidden && options.length > 0 && active >= 0) {
      event.preventDefault();
      stand(0);
    } else if (name === 'End' && !found.hidden && options.length > 0 && active >= 0) {
      event.preventDefault();
      stand(options.length - 1);
    } else if (name === 'Enter') {
      if (!found.hidden && options.length > 0) {
        event.preventDefault();
        go(options[active >= 0 ? active : 0]);
      }
    } else if (name === 'Escape') {
      if (!found.hidden) {
        event.preventDefault();
        close();
      } else if (input.value !== '') {
        input.value = '';
      } else {
        input.blur();
      }
    } else if (name === 'Tab') {
      close();
    }
  });
  // a link of the list is followed by the browser itself; the list is
  // gone then, and the box keeps what was typed
  found.addEventListener('mousedown', function (event) { event.preventDefault(); });
  found.addEventListener('click', function (event) {
    var target = event.target;
    while (target && target !== found && !(target.getAttribute && target.getAttribute('role') === 'option')) {
      target = target.parentNode;
    }
    if (target && target !== found) { close(); input.blur(); }
  });
  document.addEventListener('click', function (event) {
    if (!holder.contains(event.target)) { close(); }
  });
  document.addEventListener('keydown', function (event) {
    var where = event.target;
    var name = where && where.nodeName;
    if (event.key !== '/' || event.ctrlKey || event.metaKey || event.altKey) { return; }
    if (name === 'INPUT' || name === 'TEXTAREA' || name === 'SELECT' || (where && where.isContentEditable)) { return; }
    event.preventDefault();
    input.focus();
    input.select();
  });
})(typeof window !== 'undefined' ? window : globalThis);
// ]]>
