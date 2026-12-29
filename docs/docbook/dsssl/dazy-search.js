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

   In a set of books, whose pages lie in a directory for each book, the
   file is one for the set. What was found in the book that is read
   stands first, as in a book by itself; what was found in each other
   book stands behind it under that book's title, a few of each -- so
   the titles of a large book do not bury what the reader's own has.

   While nothing is typed the box offers the way to the index the page
   leads to (the page says it: data-index) -- in a set, the index of
   the book the page is of.

   A long name among what is found -- an identifier, a path -- is given
   the places a line may end at that the pages give it (wbr), by the
   same rule.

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
    // how a name is broken where its line ends, and which elements
    // are names
    this.wrap = data.wrap || null;
    this.names = this.wrap ? (this.wrap[4] || '').split(' ') : [];
  }

  // Is what a kind marks up a name?
  Index.prototype.named = function (kind) {
    var known = this.kinds[kind];
    return !!known && this.names.indexOf(known[1]) >= 0;
  };

  // Where a line may end in a name, and what of it is held together:
  // { breaks: [place], holds: [[from, to]] }, a place the number of the
  // character a line may end before. The rule is the pages' (the
  // stylesheet's name-plan): a run of the characters a line may end
  // behind or before has one place -- before the first it may end
  // before; else before its last character where that is another than
  // the one before it; else behind it --, only between a letter or
  // digit before it and one behind it, not between two digits, and
  // with so many letters or digits of its word on either side. A
  // character a browser ends a line behind by itself is held with the
  // one behind it where the rule gives no place there.
  Index.prototype.plan = function (text) {
    var out = { breaks: [], holds: [] };
    var wrap = this.wrap;
    var signs = this.folding.signs;
    var n = text.length;
    var i = 0;
    var after, before, least, held, ws, we, j, a, b, k, p, place, h, last;
    function white(c) { return c === ' ' || c.charCodeAt(0) === 10 || c.charCodeAt(0) === 9 || c.charCodeAt(0) === 13; }
    function letter(c) { return !white(c) && signs.indexOf(c) < 0; }
    function digit(c) { return c >= '0' && c <= '9'; }
    function special(c) { return after.indexOf(c) >= 0 || before.indexOf(c) >= 0; }
    function letters(from, to) {
      var count = 0, x;
      for (x = from; x < to; x += 1) { if (letter(text.charAt(x))) { count += 1; } }
      return count;
    }
    if (!wrap) { return out; }
    after = wrap[0];
    before = wrap[1];
    least = wrap[2];
    held = wrap[3];
    while (i < n) {
      if (white(text.charAt(i))) { i += 1; continue; }
      ws = i;
      while (i < n && !white(text.charAt(i))) { i += 1; }
      we = i;
      j = ws;
      while (j < we) {
        if (!special(text.charAt(j))) { j += 1; continue; }
        a = j;
        while (j < we && special(text.charAt(j))) { j += 1; }
        b = j;
        place = -1;
        if (a > ws && b < we && letter(text.charAt(a - 1)) && letter(text.charAt(b)) &&
            !(digit(text.charAt(a - 1)) && digit(text.charAt(b)))) {
          p = -1;
          for (k = a; k < b; k += 1) {
            if (before.indexOf(text.charAt(k)) >= 0) { p = k; break; }
          }
          if (p < 0) { p = b - a >= 2 && text.charAt(b - 1) !== text.charAt(b - 2) ? b - 1 : b; }
          if (letters(ws, p) >= least && letters(p, we) >= least) {
            place = p;
            out.breaks.push(p);
          }
        }
        for (h = a; h < b; h += 1) {
          if (held.indexOf(text.charAt(h)) >= 0 && after.indexOf(text.charAt(h)) >= 0 && h + 1 < we && h + 1 !== place) {
            last = out.holds[out.holds.length - 1];
            if (last && last[1] === h + 1) { last[1] = h + 2; } else { out.holds.push([h, h + 2]); }
          }
        }
      }
    }
    return out;
  };

  // A name as it is laid into a page: its pieces in their order, each
  // { text } or { text, held: true }, with { place: true } where a line
  // may end -- the stretch [from, to) of a text that has this plan. (A
  // place at the end of the stretch is the next stretch's, at its
  // beginning.)
  Index.prototype.laid = function (text, from, to, plan) {
    var out = [];
    var i = from;
    var b = 0;
    var h = 0;
    var stop;
    while (i < to) {
      while (b < plan.breaks.length && plan.breaks[b] < i) { b += 1; }
      while (h < plan.holds.length && (plan.holds[h][0] < i || plan.holds[h][1] > to)) { h += 1; }
      if (b < plan.breaks.length && plan.breaks[b] === i) {
        out.push({ place: true });
        b += 1;
        continue;
      }
      if (h < plan.holds.length && plan.holds[h][0] === i) {
        out.push({ text: text.slice(i, plan.holds[h][1]), held: true });
        i = plan.holds[h][1];
        h += 1;
        continue;
      }
      stop = to;
      if (b < plan.breaks.length && plan.breaks[b] < stop) { stop = plan.breaks[b]; }
      if (h < plan.holds.length && plan.holds[h][0] < stop) { stop = plan.holds[h][0]; }
      out.push({ text: text.slice(i, stop) });
      i = stop;
    }
    return out;
  };

  // The book a place is in, in a set: its number among the books; null
  // for a place in none, and in a document that is no set.
  function bookOf(place) {
    return typeof place[2] === 'number' ? place[2] : null;
  }

  // An entry as one book has it: its places there, and the lines under
  // it that have some. What it refers to stays with it; an entry that
  // only refers is taken where `home` says so. null for an entry
  // nothing of which is in that book.
  function only(entry, book, home) {
    var places = entry[1].filter(function (place) { return bookOf(place) === book; });
    var under = [];
    var i, line;
    for (i = 0; i < entry[4].length; i += 1) {
      line = only(entry[4][i], book, home);
      if (line) { under.push(line); }
    }
    if (places.length === 0 && under.length === 0 && !(home && entry[1].length === 0 && entry[4].length === 0)) { return null; }
    return [entry[0], places, entry[2], entry[3], under, entry[5]];
  }

  // What was found, book by book: the book that is read first (here: its
  // number, null on a page of the set itself), then what is in no book,
  // then the others in their order --
  //   [{ book, here, entries: [hit], titles: [hit] }]
  // An entry that was found by a line under it is in a book only where
  // that book has such a line; one that only refers to another stands
  // with the book that is read, or with the first. A document that is
  // no set of books is one group, book undefined, with all that was
  // found.
  Index.prototype.grouped = function (result, here) {
    var books = this.data.books || [];
    var folding = this.folding;
    var typed = result.typed;
    var bare = folding.front(typed) === 0;
    var order = [];
    var groups = [];
    var i, k, book, group, hit, entry, home;
    function has(lines) {
      var n;
      for (n = 0; n < lines.length; n += 1) {
        if (folding.find(folding.fold(lines[n][0]), typed, bare) || has(lines[n][4])) { return true; }
      }
      return false;
    }
    if (books.length < 2) {
      return [{ book: undefined, here: true, entries: result.entries, titles: result.titles }];
    }
    if (typeof here === 'number' && here >= 0 && here < books.length) { order.push(here); } else { here = null; }
    order.push(null);
    for (i = 0; i < books.length; i += 1) { if (i !== here) { order.push(i); } }
    home = here === null ? 0 : here;
    for (k = 0; k < order.length; k += 1) {
      book = order[k];
      group = { book: book, here: book !== null && book === here, entries: [], titles: [] };
      for (i = 0; i < result.entries.length; i += 1) {
        hit = result.entries[i];
        entry = only(hit.entry, book, book === home);
        if (entry && hit.at < 0 && !has(entry[4])) { entry = null; }
        if (entry) {
          group.entries.push({ entry: entry, number: hit.number, rank: hit.rank, at: hit.at, length: hit.length });
        }
      }
      for (i = 0; i < result.titles.length; i += 1) {
        hit = result.titles[i];
        if ((typeof hit.title[3] === 'number' ? hit.title[3] : null) === book) { group.titles.push(hit); }
      }
      if (group.entries.length > 0 || group.titles.length > 0) { groups.push(group); }
    }
    return groups;
  };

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
      out.push({ text: text.slice(from, to), from: from, typed: end >= 0 && from >= at && to <= end, kind: kind, mark: mark });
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
  var source = holder.getAttribute('data-source') || '';
  // the way from this page to the directory the file lies in: every
  // address the file says is one from there
  var base = source.slice(0, source.lastIndexOf('/') + 1);
  // the book this page is of, in a set
  var here = holder.getAttribute('data-book') === null ? null : Number(holder.getAttribute('data-book'));
  // the index this page leads to, as an address from this page: in a
  // set of books it is the index of the page's own book
  var own = holder.getAttribute('data-index');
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
    script = element('script', { src: source });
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
    var to = into, open = null, plan = null, i, k, piece, kind, target, laid, begin;
    for (i = 0; i < pieces.length; i += 1) {
      piece = pieces[i];
      if (piece.kind === null) {
        to = into;
        plan = null;
      } else if (piece.mark !== open) {
        kind = index.kinds[piece.kind] || ['span', ''];
        to = element(kind[0], { 'class': kind[1] });
        into.appendChild(to);
        // (a name: where a line may end in it, counted in its own text)
        plan = index.named(piece.kind) ? index.plan(text.slice(marks[piece.mark], marks[piece.mark + 1])) : null;
      }
      open = piece.mark;
      target = piece.typed ? element('mark', {}) : to;
      if (plan) {
        begin = piece.from - marks[piece.mark];
        laid = index.laid(text.slice(marks[piece.mark], marks[piece.mark + 1]), begin, begin + piece.text.length, plan);
        for (k = 0; k < laid.length; k += 1) {
          if (laid[k].place) {
            // (the leave to end the line stands outside what was typed)
            to.appendChild(element('wbr', {}));
            if (piece.typed && target.firstChild) { to.appendChild(target); target = element('mark', {}); }
          } else if (laid[k].held) {
            target.appendChild(element('span', { 'class': 'nb' }, laid[k].text));
          } else {
            target.appendChild(document.createTextNode(laid[k].text));
          }
        }
      } else {
        target.appendChild(document.createTextNode(piece.text));
      }
      if (piece.typed && target.firstChild) { to.appendChild(target); }
    }
  }

  function option(into, address, classes) {
    serial += 1;
    var made = element('a', { role: 'option', id: 'dazy-option-' + serial, href: base + address, 'class': classes, 'aria-selected': 'false', tabindex: '-1' });
    into.appendChild(made);
    options.push(made);
    return made;
  }

  function place(into, where, bare) {
    var books = index.data.books || [];
    var title = where[3] ? element('strong', {}, where[0]) : document.createTextNode(where[0]);
    // (under the title of its book a place does not say the book again)
    if (!bare && typeof where[2] === 'number' && books[where[2]] !== undefined) {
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
  function line(into, entry, level, at, length, number, bare) {
    var depth = level === 0 ? '' : level === 1 ? ' under' : ' under deeper';
    var places = entry[1];
    var head, i, made;
    if (places.length === 1) {
      made = option(into, places[0][1], 'entry' + depth);
      marked(made, entry[0], at, length, entry[5]);
      made.appendChild(element('span', { 'class': 'where' }));
      place(made.lastChild, places[0], bare);
    } else {
      head = element('div', { 'class': 'entry' + depth, role: 'presentation' });
      marked(head, entry[0], at, length, entry[5]);
      into.appendChild(head);
      for (i = 0; i < places.length && i < 5; i += 1) {
        place(option(into, places[i][1], 'place' + depth), places[i], bare);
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

  function lines(into, entries, level, typed, number, bare) {
    var i, at;
    for (i = 0; i < entries.length; i += 1) {
      at = index.folding.fold(entries[i][0]).indexOf(typed);
      line(into, entries[i], level, at, typed.length, number, bare);
      lines(into, entries[i][4], level + 1, typed, number, bare);
    }
  }

  // The entries of one group, so many at most, and how many there are
  // more.
  function entriesOf(into, hits, most, typed, bare) {
    var i, hit;
    for (i = 0; i < hits.length && i < most; i += 1) {
      hit = hits[i];
      line(into, hit.entry, 0, hit.at, hit.length, hit.number, bare);
      lines(into, hit.entry[4], 1, typed, hit.number, bare);
    }
    if (hits.length > most) {
      into.appendChild(element('p', { 'class': 'more', role: 'presentation' },
        (hits.length - most) + ' ' + (bare ? words().moreBook || 'more in this book' : words().more || 'more in the index')));
    }
  }

  // ... and its titles.
  function titlesOf(into, hits, most, bare) {
    var i, hit, made;
    for (i = 0; i < hits.length && i < most; i += 1) {
      hit = hits[i];
      made = option(into, hit.title[2], 'title');
      if (!bare && typeof hit.title[3] === 'number' && (index.data.books || [])[hit.title[3]] !== undefined) {
        made.appendChild(element('span', { 'class': 'book' }, index.data.books[hit.title[3]] + ': '));
      }
      if (hit.title[0]) { made.appendChild(element('span', { 'class': 'label' }, hit.title[0])); }
      marked(made, hit.title[1], hit.at, hit.length, hit.title[4]);
    }
    if (bare && hits.length > most) {
      into.appendChild(element('p', { 'class': 'more', role: 'presentation' },
        (hits.length - most) + ' ' + (words().moreBook || 'more in this book')));
    }
  }

  function show() {
    var text = input.value;
    var most = (index && index.data.most) || [12, 8, 3];
    var result, group, groups, g, i, count, name, few, way;
    options = [];
    active = -1;
    found.textContent = '';
    input.removeAttribute('aria-activedescendant');
    if (!index) {
      close();
      return;
    }
    if (text.trim() === '') {
      // nothing typed yet: the way to the index itself -- to the one
      // this page leads to, else to the one the file says
      if (own !== null) {
        way = option(found, '', 'title');
        way.setAttribute('href', own);
        way.textContent = words().index || 'Index';
        open();
      } else if (index.data.index) {
        option(found, index.data.index[0], 'title').textContent = words().index || 'Index';
        open();
      } else {
        close();
      }
      status.textContent = '';
      return;
    }
    result = index.search(text);
    groups = index.grouped(result, here);
    few = typeof most[2] === 'number' ? most[2] : 3;
    for (g = 0; g < groups.length; g += 1) {
      if (groups[g].here) {
        // the document, or the book that is read: the entries of the
        // index, and under them the titles
        if (groups[g].entries.length > 0) {
          group = element('div', { role: 'group', 'aria-label': words().index || 'Index' });
          group.appendChild(element('p', { 'class': 'group', role: 'presentation' }, words().index || 'Index'));
          entriesOf(group, groups[g].entries, most[0], result.typed, groups[g].book !== undefined);
          found.appendChild(group);
        }
        if (groups[g].titles.length > 0) {
          group = element('div', { role: 'group', 'aria-label': words().titles || 'In titles' });
          group.appendChild(element('p', { 'class': 'group', role: 'presentation' }, words().titles || 'In titles'));
          titlesOf(group, groups[g].titles, most[1], groups[g].book !== undefined);
          found.appendChild(group);
        }
      } else {
        // another book: under its title -- which leads to it --, a few
        // entries and a few titles
        name = groups[g].book === null ? index.data.title || '' : index.data.books[groups[g].book];
        group = element('div', { role: 'group', 'aria-label': name });
        if (groups[g].book !== null && (index.data.bookPages || [])[groups[g].book]) {
          // (a link, and none of what the arrows go through: Enter leads
          // to what was found first, not to a book)
          group.appendChild(element('a', { 'class': 'group book', href: base + index.data.bookPages[groups[g].book], tabindex: '-1' }, name));
        } else {
          group.appendChild(element('p', { 'class': 'group book', role: 'presentation' }, name));
        }
        entriesOf(group, groups[g].entries, few, result.typed, true);
        titlesOf(group, groups[g].titles, few, true);
        found.appendChild(group);
      }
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
