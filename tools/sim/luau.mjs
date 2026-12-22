// Kis Luau -> JavaScript fordító a szimulátorhoz. Nem teljes: azt a részhalmazt tudja,
// amit a src/ használ; ismeretlen szintaxisnál hibát dob a sorszámmal.
// Minden Luau-függvényből generátor lesz, így a task.wait bárhol megállíthatja.

const KEYWORDS = new Set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split(" "));

function lex(src, file) {
  const out = []; let i = 0, line = 1;
  const re = /(\s+)|(--\[\[[\s\S]*?\]\]|--[^\n]*)|([A-Za-z_]\w*)|(0x[\da-fA-F]+|\d[\d_]*\.?\d*(?:[eE][+-]?\d+)?|\.\d+)|("(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*')|(\.\.\.|\.\.=|\/\/=|\.\.|\/\/|==|~=|<=|>=|::|->|\+=|-=|\*=|\/=|%=|\^=|[-+*\/%^#<>=(){}\[\];:,.?|&])/y;
  while (i < src.length) {
    re.lastIndex = i; const m = re.exec(src);
    if (!m) throw new Error(`${file}:${line}: ismeretlen karakter ${JSON.stringify(src[i])}`);
    if (m[3]) out.push({ t: KEYWORDS.has(m[3]) ? "kw" : "id", v: m[3], line });
    else if (m[4]) out.push({ t: "num", v: m[4].replace(/_/g, ""), line });
    else if (m[5]) out.push({ t: "str", v: m[5], line });
    else if (m[6]) out.push({ t: "op", v: m[6], line });
    line += m[0].split("\n").length - 1; i = re.lastIndex;
  }
  out.push({ t: "eof", v: "<eof>", line });
  return out;
}

const PREC = { or: [1, 1], and: [2, 2], "<": [3, 3], ">": [3, 3], "<=": [3, 3], ">=": [3, 3], "~=": [3, 3], "==": [3, 3], "..": [5, 4], "+": [6, 6], "-": [6, 6], "*": [7, 7], "/": [7, 7], "//": [7, 7], "%": [7, 7], "^": [10, 9] };
const OPS = { "+": "add", "-": "sub", "*": "mul", "/": "div", "//": "idiv", "%": "mod", "^": "pow", "..": "concat", "<": "lt", ">": "gt", "<=": "le", ">=": "ge" };

export function compile(src, file) {
  const toks = lex(src, file); let p = 0; let scopes = [new Map()], uid = 0;
  const peek = (n = 0) => toks[p + n];
  const is = (v, n = 0) => peek(n).v === v && peek(n).t !== "str";
  const fail = (what) => { throw new Error(`${file}:${peek().line}: ${what}, de ezt találtam: ${peek().v}`); };
  const accept = (v) => is(v) ? (p++, true) : false;
  const expect = (v) => { if (!accept(v)) fail(`'${v}' kellene`); };
  const ident = () => { if (peek().t !== "id") fail("név kellene"); return toks[p++].v; };
  const declare = (n) => { const js = `${n}$${++uid}`; scopes.at(-1).set(n, js); return js; };
  const lookup = (n) => { for (let i = scopes.length - 1; i >= 0; i--) if (scopes[i].has(n)) return scopes[i].get(n); return null; };
  const scoped = (f) => { scopes.push(new Map()); const r = f(); scopes.pop(); return r; };

  // --- típusok: csak átlépjük őket
  function type() {
    accept("|");
    do { simpleType(); while (accept("?")); } while (accept("|") || accept("&"));
  }
  function simpleType() {
    if (accept("(")) {
      while (!is(")")) { if (peek().t === "id" && is(":", 1)) p += 2; accept("..."); type(); if (!accept(",")) break; }
      expect(")"); if (accept("->")) type();
    } else if (accept("{")) {
      while (!is("}")) {
        if (accept("[")) { type(); expect("]"); expect(":"); type(); }
        else if (peek().t === "id" && is(":", 1)) { p += 2; type(); }
        else type();
        if (!accept(",") && !accept(";")) break;
      }
      expect("}");
    } else if (peek().t === "str" || is("nil") || is("true") || is("false")) p++;
    else {
      ident(); while (accept(".")) ident();
      if (accept("<")) { do type(); while (accept(",")); expect(">"); }
    }
  }

  // --- kifejezések: { js, multi } ; a multi egy tömböt ad vissza (több visszatérési érték)
  const one = (e) => e.multi ? `(${e.js})[0]` : e.js;
  const list = (es) => `[${es.map((e, i) => e.multi && i === es.length - 1 ? `...${e.js}` : one(e)).join(",")}]`;
  function exprs() { const r = [expr()]; while (accept(",")) r.push(expr()); return r; }

  function funcBody(self) {
    return scoped(() => {
      expect("("); const params = self ? [declare("self")] : []; let rest = "";
      while (!is(")")) {
        if (accept("...")) { rest = "...$va"; if (accept(":")) type(); break; }
        params.push(declare(ident())); if (accept(":")) type();
        if (!accept(",")) break;
      }
      expect(")"); if (accept(":")) type();
      const body = block(); expect("end");
      return `(function*(${[...params, ...(rest ? [rest] : [])].join(",")}){${body}return [];})`;
    });
  }
  function table() {
    const items = [];
    while (!is("}")) {
      if (accept("[")) { const k = one(expr()); expect("]"); expect("="); items.push(`[1,${k},${one(expr())}]`); }
      else if (peek().t === "id" && is("=", 1)) { const k = ident(); p++; items.push(`[1,${JSON.stringify(k)},${one(expr())}]`); }
      else { const e = expr(); items.push(e.multi && is("}") ? `[2,${e.js}]` : `[0,${one(e)}]`); }
      if (!accept(",") && !accept(";")) break;
    }
    expect("}");
    return `R.table([${items.join(",")}])`;
  }
  function primary() {
    const t = peek(); let e;
    if (accept("(")) { e = { js: `(${one(expr())})` }; expect(")"); }
    else if (t.t === "id") { p++; const l = lookup(t.v); e = { js: l ?? `R.global(${JSON.stringify(t.v)},${t.line})`, name: l, assign: true }; }
    else fail("kifejezés kellene");
    for (;;) {
      const line = peek().line;
      if (accept(".")) { const k = JSON.stringify(ident()); e = { js: `R.index(${one(e)},${k},${line})`, obj: one(e), key: k, assign: true }; }
      else if (accept("[")) { const k = one(expr()); expect("]"); e = { js: `R.index(${one(e)},${k},${line})`, obj: one(e), key: k, assign: true }; }
      else if (is(":") ) { p++; const m = ident(); const a = args(); e = { js: `(yield* R.method(${one(e)},${JSON.stringify(m)},${a},${line}))`, multi: true, call: true }; }
      else if (is("(") || is("{") || peek().t === "str") { const a = args(); e = { js: `(yield* R.call(${one(e)},${a},${line}))`, multi: true, call: true }; }
      else return e;
    }
  }
  function args() {
    if (peek().t === "str") return `[${toks[p++].v}]`;
    if (accept("{")) return `[${table()}]`;
    expect("("); if (accept(")")) return "[]";
    const a = exprs(); expect(")"); return list(a);
  }
  function simple() {
    const t = peek();
    let e;
    if (t.t === "num" || t.t === "str") { p++; e = { js: t.v }; }
    else if (accept("nil")) e = { js: "undefined" };
    else if (accept("true")) e = { js: "true" };
    else if (accept("false")) e = { js: "false" };
    else if (accept("...")) e = { js: "$va", multi: true };
    else if (accept("function")) e = { js: funcBody(false) };
    else if (accept("{")) e = { js: table() };
    else if (accept("if")) {
      const c = one(expr()); expect("then"); const a = one(expr()); let b;
      if (is("elseif")) { toks[p] = { ...toks[p], v: "if" }; b = one(simple()); } else { expect("else"); b = one(expr()); }
      e = { js: `(R.t(${c})?${a}:${b})` };
    } else e = primary();
    while (accept("::")) { type(); e = { js: one(e) }; }
    return e;
  }
  function expr(limit = 0) {
    let l; const line = peek().line;
    if (accept("not")) l = { js: `(!R.t(${one(expr(8))}))` };
    else if (accept("-")) l = { js: `R.unm(${one(expr(8))},${line})` };
    else if (accept("#")) l = { js: `R.len(${one(expr(8))},${line})` };
    else l = simple();
    while (peek().t !== "str" && PREC[peek().v] && PREC[peek().v][0] > limit) {
      const op = toks[p++]; const r = one(expr(PREC[op.v][1])); const a = one(l);
      if (op.v === "and") l = { js: `(R.t($t=${a})?${r}:$t)`, tmp: true };
      else if (op.v === "or") l = { js: `(R.t($t=${a})?$t:${r})`, tmp: true };
      else if (op.v === "==") l = { js: `R.eq(${a},${r})` };
      else if (op.v === "~=") l = { js: `(!R.eq(${a},${r}))` };
      else l = { js: `R.${OPS[op.v]}(${a},${r},${op.line})` };
      // a közös $t felülíródhat beágyazásnál, ezért saját hatókörbe zárjuk
      if (l.tmp) l = { js: op.v === "and" ? `(yield* (function*(){let $t=${a};return R.t($t)?${r}:$t})())` : `(yield* (function*(){let $t=${a};return R.t($t)?$t:${r}})())` };
    }
    return l;
  }

  // --- utasítások
  const setTo = (target, value, line) => target.key ? `R.setindex(${target.obj},${target.key},${value},${line});` : target.name ? `${target.name}=${value};` : fail("globális változó írása");
  function block() {
    return scoped(() => {
      let js = "";
      while (!["end", "else", "elseif", "until", "<eof>"].includes(peek().v) || peek().t === "str") {
        if (accept("return")) {
          const v = ["end", "else", "elseif", "until", "<eof>", ";"].includes(peek().v) ? "[]" : list(exprs());
          accept(";"); return js + `return ${v};`;
        }
        js += statement() + "\n"; accept(";");
      }
      return js;
    });
  }
  function statement() {
    const line = peek().line;
    if (accept("break")) return "break;";
    if (is("continue") && !is("(", 1) && !is(".", 1) && !is("=", 1)) { p++; return "continue;"; }
    if ((is("type") || (is("export") && is("type", 1))) && (peek(1).t === "id")) {
      accept("export"); p++; ident(); expect("="); type(); return "";
    }
    if (accept("local")) {
      if (accept("function")) { const n = declare(ident()); return `let ${n};${n}=${funcBody(false)};`; }
      const names = []; do { names.push(ident()); if (accept(":")) type(); } while (accept(","));
      const values = accept("=") ? exprs() : [];
      if (names.length === 1 && values.length === 1) { const v = one(values[0]); return `let ${declare(names[0])}=${v};`; }
      const v = list(values); return `let [${names.map(declare).join(",")}]=${v};`;
    }
    if (accept("function")) {
      const base = ident(); let target = { js: lookup(base), name: lookup(base) }, self = false;
      if (!target.name) fail(`ismeretlen név: ${base}`);
      while (is(".") || is(":")) { self = toks[p++].v === ":"; target = { js: `R.index(${target.js},"${peek().v}",${line})`, obj: target.js, key: JSON.stringify(ident()) }; if (self) break; }
      return setTo(target, funcBody(self), line);
    }
    if (accept("do")) { const b = block(); expect("end"); return `{${b}}`; }
    if (accept("while")) { const c = one(expr()); expect("do"); const b = block(); expect("end"); return `while(R.t(${c})){${b}}`; }
    if (accept("if")) {
      let js = `if(R.t(${one(expr())})){`; expect("then"); js += block() + "}";
      while (is("elseif")) { p++; js += `else if(R.t(${one(expr())})){`; expect("then"); js += block() + "}"; }
      if (accept("else")) js += `else{${block()}}`;
      expect("end"); return js;
    }
    if (accept("for")) {
      const names = []; do { names.push(ident()); if (accept(":")) type(); } while (accept(","));
      if (accept("=")) {
        const a = exprs().map(one); expect("do"); const step = a[2] ?? "1";
        return scoped(() => { const n = declare(names[0]); const b = block(); expect("end"); const s = `$s${++uid}`; return `for(let ${s}=${a[0]},$e=${a[1]},$d=${step};$d>0?${s}<=$e:${s}>=$e;${s}+=$d){let ${n}=${s};${b}}`; });
      }
      expect("in"); const it = list(exprs()); expect("do");
      return scoped(() => { const ns = names.map(declare); const b = block(); expect("end"); return `for(let [${ns.join(",")}] of R.iter(${it},${line})){${b}}`; });
    }
    const e = primary();
    if (e.call) return e.js + ";";
    const m = /^(\+|-|\*|\/|\/\/|%|\^|\.\.)=$/.exec(peek().v);
    if (m) { p++; const v = one(expr()); return setTo(e, `R.${OPS[m[1]]}(${e.js},${v},${line})`, line); }
    const targets = [e]; while (accept(",")) targets.push(primary());
    expect("=");
    const values = exprs();
    if (targets.length === 1) return setTo(e, one(values[0]), line);
    return `{const $v=${list(values)};${targets.map((t, i) => setTo(t, `$v[${i}]`, line)).join("")}}`;
  }

  const body = block(); if (peek().t !== "eof") fail("fájlvég kellene");
  return new Function("R", `return function*(){"use strict";let $t;${body}return [];}`);
}
