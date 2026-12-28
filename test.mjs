// node test.mjs — checks core/logic.js
import { readFileSync } from "node:fs"
import assert from "node:assert/strict"
const src = readFileSync(new URL("core/logic.js", import.meta.url), "utf8").replace(".pragma library", "")
const names = [...src.matchAll(/^(?:var|function) (\w+)/gm)].map(m => m[1])
const L = new Function(`${src}; return {${names}}`)()

// Every option on the settings page exists, with a default that its control can show.
for (const o of L.OPTIONS) {
    if (o.m) assert(L.MODULES[o.m], o.m)
    if (o.many) assert(L.get(L.DEFAULTS, o.k).every(x => o.many.includes(x)), o.k)
    const v = L.get(L.DEFAULTS, o.k)
    assert.notEqual(v, undefined, o.k)
    if (o.o) assert(o.o.some(x => (Array.isArray(x) ? x[0] : x) === v), o.k)
    if (o.r) assert(v >= o.r[0] && v <= o.r[1], o.k)
}
for (const [n, l] of Object.entries(L.LOOKS)) L.merge(L.DEFAULTS, l), ["look", "bar"].forEach(k => assert.deepEqual(Object.keys(l[k]).sort(), Object.keys(L.LOOKS.Islands[k]).sort(), n))
for (const m of Object.keys(L.MODULES)) { assert(L.DEFAULTS.mod[m], m); readFileSync(new URL(`modules/${L.file(m)}.qml`, import.meta.url)) }
assert.equal(L.file("custom:x"), "custom"); assert.equal(L.file("spacer2"), "spacer"); assert.equal(L.file("cpu"), "load"); assert.equal(L.file("night"), "button")

// A wrong value falls back alone, unknown keys survive.
const c = L.merge(L.DEFAULTS, { bar: { height: "tall", gap: 3, left: "x" }, custom: { a: { exec: "date" } } })
assert.equal(c.bar.height, 40); assert.equal(c.bar.gap, 3); assert(Array.isArray(c.bar.left)); assert.equal(c.custom.a.exec, "date")
const own = { a: { b: 1 } }, next = L.put(own, "a.c.d", 2)
assert.deepEqual(next, { a: { b: 1, c: { d: 2 } } }); assert.deepEqual(own, { a: { b: 1 } })

// The spring arrives, and many small steps equal one large one.
for (const z of [0.4, 0.8, 1]) {
    let s = [0, 0]
    for (let i = 0; i < 100; i++) s = L.spring(...s, 1, 15, z, 0.002)
    const one = L.spring(0, 0, 1, 15, z, 0.2)
    assert(Math.abs(s[0] - one[0]) < 1e-9 && Math.abs(s[1] - one[1]) < 1e-9)
    assert(Math.abs(L.spring(0, 0, 1, 15, z, 5)[0] - 1) < 1e-6)
}

// Nothing overlaps or leaves the screen, whatever the arrangement; hidden modules take no room.
const zones = [["a", "b"], ["p"], ["c", "d", "e"]]
for (const align of ["centred", "packed", "spread"]) for (const W of [700, 1366, 1920, 2560])
    for (const want of [{ a: 100, b: 80, p: 200, c: 90, d: 0, e: 60 }, { a: 20, b: 0, p: 200, c: 300, d: 40, e: 40 }, { a: 50, b: 50, p: 0, c: 50, d: 50, e: 50 }]) {
        const xs = L.place(zones, want, W, 8, 8, align), shown = zones.flat().filter(n => want[n])
        assert.deepEqual(Object.keys(xs).sort(), [...shown].sort())
        shown.forEach((n, i) => { assert(xs[n] >= 8 && xs[n] + want[n] <= W - 8 + 1, `${align} ${W} ${n}`); if (i) assert(xs[n] >= xs[shown[i - 1]] + want[shown[i - 1]] + 7) })
        if (align !== "packed" && want.p && W >= 1366) assert(Math.abs(xs.p + 100 - W / 2) <= 1)
    }

const t = L.tasks([{ app: "x" }, { app: "foot" }, { app: "x" }], ["foot", "code"], a => a)
assert.deepEqual(t.order, ["foot", "code", "x"]); assert.equal(t.by.x.length, 2); assert.equal(t.by.code.length, 0)
assert(L.score("fire", "Firefox") > L.score("fox", "Firefox")); assert.equal(L.score("zzz", "Firefox"), 0)
assert.equal(L.calc("2 + 3*4"), 14); assert.equal(L.calc("0.1+0.2"), 0.3); assert.equal(L.calc("2^10"), 1024)
for (const no of ["42", "firefox", "alert(1)", "1/0", "2+", "a+1", "constructor(1)"]) assert.equal(L.calc(no), null, no)
assert.equal(L.bytes(1536), "1.5 KB".replace("1.5", "2")); assert.equal(L.bytes(12.6e9), "11.7 GB")
assert.equal(L.countdown(3725), "1:02:05"); assert.equal(L.countdown(65), "1:05"); assert.equal(L.span(90000), "1d 1h")
for (const [s, n] of [["90", 5400], ["1h 30", 5400], ["2.5h", 9000], ["45s", 45], ["10 min", 600], ["soon", 0], ["", 0]]) assert.equal(L.duration(s), n, s)
const ly = L.lrc("[00:10.50]b\n[00:01.00][00:20.00]a\n[ar:x]")
assert.equal(L.lineAt(ly, 0), ""); assert.equal(L.lineAt(ly, 11), "b"); assert.equal(L.lineAt(ly, 25), "a")
// Karaoke: the pieces of a line follow each other, each from its beginning to its end.
const long = [{ t: 0, s: "one two three four five six" }, { t: 4, s: "" }]
assert.deepEqual(L.sing(long, 0, 80), { s: long[0].s, sung: long[0].s.indexOf(" ") }); assert.equal(L.sing(long, 5, 80).s, "")
const bits = []; for (let t = 0; t < 4; t += 0.05) { const b = L.sing(long, t, 10); assert(b.sung >= 0 && b.sung <= b.s.length && /^( |$)/.test(b.s.slice(b.sung)) && b.s.length <= 10); if (bits.at(-1) !== b.s) bits.push(b.s) }
assert.equal(bits.join(" "), long[0].s)
assert.equal(L.convert("5 km in mi"), "3.10686 mi"); assert.equal(L.convert("100 f to c"), "37.78 °C"); assert.equal(L.convert("0 c in k"), "273.15 °K")
for (const no of ["5 km in kg", "km in mi", "fire", "5 constructor in m"]) assert.equal(L.convert(no), null, no)
assert.equal(L.group(["GTK", "Utility", "Development"]), "Development"); assert.equal(L.group(["Qt"]), "Other"); assert.equal(L.group([]), "Other")
for (const o of L.OPTIONS.filter(o => o.many)) for (const n of o.many) assert(readFileSync(new URL("core/Acts.qml", import.meta.url), "utf8").includes(`        ${n}: {`), n)
// Agents: what each message of the hook makes of a session.
const say = (...ms) => ms.reduce((map, m, i) => L.heard(map, { sid: "a", agent: "claude", cwd: "/x/bar", pid: 7, ...m }, i + 1), {})
const turn = [{ ev: "SessionStart" }, { ev: "UserPromptSubmit", target: "fix it\nplease" }, { ev: "PreToolUse", tool: "Bash", target: "npm  test" }]
assert.deepEqual(say(...turn).a, { sid: "a", agent: "claude", cwd: "/x/bar", pid: 7, state: "working", task: "fix it", doing: "Running npm test", text: "", since: 2, ts: 3 })
assert.equal(say(...turn, { ev: "PermissionRequest", tool: "Bash" }).a.state, "waiting"); assert.equal(say(...turn, { ev: "PermissionRequest" }, { ev: "PreToolUse", tool: "Read" }).a.since, 2)
const over = say(...turn, { ev: "Stop", text: "All good" }, { ev: "Notification", text: "Claude is waiting for your input" }).a
assert.equal(over.state, "done"); assert.equal(over.took, 2); assert.equal(over.text, "All good")
assert.deepEqual(say(...turn, { ev: "SessionEnd" }), {}); assert.deepEqual(L.heard({}, { sid: "../x", ev: "Stop" }, 1), {}); assert.deepEqual(L.heard({}, { sid: "a", ev: "Other" }, 1), {})
const before = say(...turn); L.heard(before, { sid: "a", ev: "Stop" }, 9); assert.equal(before.a.state, "working")
const who = (state, name, seen) => ({ state, name, seen })
assert.equal(L.gist([], []), null); assert.equal(L.gist([who("done", "bar", true)], []), null)
assert.deepEqual(L.gist([who("done", "bar"), who("working", "x")], []), { title: "bar is done", more: 0, tone: "good" })
assert.equal(L.gist([who("done", "bar"), who("waiting", "x")], []).title, "x needs you")
assert.equal(L.gist([], [{ name: "bar", tool: "mcp__mail__send_it", questions: [] }, {}]).title, "bar wants to use send it")
assert.equal(L.spoken("file_path: /a/b\nold_string: x\nnew_string: y\nreplace_all: False"), "/a/b\n\nBefore\nx\n\nAfter\ny"); assert.equal(L.spoken("rm -rf x"), "rm -rf x")
assert.equal(L.linked("See [a <b>](https://www.x.org/p?q=1&r=2).\nEnd"), 'See <a href="https://www.x.org/p?q=1&amp;r=2">a &lt;b&gt;</a> (x.org).<br>End')
assert.equal(L.linked("<img src='http://e.vil/x'>"), "&lt;img src='<a href=\"http://e.vil/x'\">e.vil</a>&gt;"); assert.equal(L.linked("[x](javascript:alert)"), "[x](javascript:alert)")
assert.equal(L.folder("/home/me/", "/home/me"), "~"); assert.equal(L.folder("/a/b/", "/home/me"), "b")
// The companion's brain can only set what has fixed values.
assert.deepEqual(L.orders("Done!\n[[do night]]\n[[set bar.edge top]]"), { text: "Done!", orders: [{ what: "do", rest: "night" }, { what: "set", rest: "bar.edge top" }] })
assert.equal(L.orders("Sure [[do ni").text, "Sure"); assert.equal(L.orders("a[0][1]").text, "a[0][1]")
assert.equal(L.setting("bar.edge", "top"), "top"); assert.equal(L.setting("bar.edge", "side"), undefined); assert.equal(L.setting("bar.height", "900"), 64); assert.equal(L.setting("look.blur", "off"), false)
assert.equal(L.setting("services.weekStart", "0"), 0); assert.equal(L.setting("look.accent", "red"), undefined); assert.deepEqual(L.setting("quick.tiles", "dark, rm, night"), ["dark", "night"])
for (const k of ["services.lock", "services.search", "mod.companion.start", "mod.companion.url", "mod.companion.brain", "mod.companion.does", "mod.companion.web", "mod.companion.agents", "on.pill.left", "custom.x.exec"]) assert.equal(L.setting(k, "claude"), undefined, k)
assert(L.guide().includes("bar.edge (Edge): bottom|top")); assert(!L.guide().includes("lock-session"))
const cu = L.curve([0, 1, 0, 0.5], 4); assert.equal(cu.length, 13); assert(cu.every(v => v >= 0 && v <= 1)); assert.equal(cu[4], 1)
for (const n of Object.keys(L.LOOKS)) assert(L.ABOUT[n], n)
{ const x = L.place([["a"], ["b"], ["c"]], { a: 10, b: 10, c: 10 }, 200, 2, 0, "packed", 20); assert.deepEqual([x.b - x.a, x.c - x.b], [30, 30]); const y = L.place([["a"], ["b"], ["c"]], { a: 10, c: 10 }, 200, 2, 0, "packed", 20); assert.equal(y.c - y.a, 30) }
{ // The island under the pointer stays, whatever its neighbours do, but nothing leaves the screen.
    const z = [["a"], ["b"], ["c", "d"]], at = (w, align, held) => L.hold(L.place(z, w, 200, 2, 0, align), w, z, align, held, 200), w = { a: 10, b: 0, c: 10, d: 10 }, was = at(w, "packed", null)
    const now = at({ ...w, b: 60 }, "packed", { name: "c", x: was.c }); assert.equal(now.c, was.c); assert.equal(now.d, was.d); assert(now.a < was.a)
    assert.equal(at({ ...w, b: 140 }, "packed", { name: "c", x: was.c }).a, 0); assert.equal(at({ ...w, d: 40 }, "spread", { name: "c", x: 178 }).a, 0); assert.deepEqual(at(w, "packed", { name: "b", x: 5 }), was)
}
for (const n of L.DEFAULTS.bar.tucked) assert(L.DEFAULTS.bar.right.includes(n), n)
for (const n of Object.keys(L.MODULES)) assert(L.ICONS[n], n)
assert.equal(L.song("Song (Official Video)"), "Song"); assert.equal(L.song("Song (Part 2)"), "Song (Part 2)")
assert.equal(L.accent([{ h: 0, s: 0, l: 0.5 }]), null); assert.equal(L.accent([{ h: 0.1, s: 0.9, l: 0.02 }, { h: 0.6, s: 0.5, l: 0.5 }]).h, 0.6)
for (const first of [0, 1, 6]) for (let m = 0; m < 24; m++) {
    const w = L.weeks(new Date(2026, m, 15), first, true)
    assert.equal(w.length % 7, 0); assert.equal(w[0].getDay(), first)
    assert.equal(w.filter(d => d.getMonth() === m % 12).length, new Date(2026, m + 1, 0).getDate())
}
assert.equal(L.weeks(new Date(2026, 11, 25), 1, false)[0].getDate(), 21)
console.log("ok")
