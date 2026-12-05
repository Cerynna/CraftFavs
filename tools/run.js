// Banc d'essai hors du jeu de CraftFavs.
// 1. Syntaxe Lua 5.1 (celle de WoW) de chaque fichier de l'addon, avec luaparse.
// 2. Chaque scenario de tools/tests/*.lua tourne dans un Lua neuf (fengari) avec
//    les bouchons de WoW (tools/stubs.lua) ; le scenario charge l'addon lui-meme.
// Usage : node tools/run.js [motif de scenario]
'use strict';
const fs = require('fs');
const path = require('path');
const luaparse = require('luaparse');
process.env.FENGARICONF = JSON.stringify({ LUA_COMPAT_FLOATSTRING: true });
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');

const TOOLS = __dirname;
const ROOT = path.resolve(TOOLS, '..');
const ADDON = path.join(ROOT, 'CraftFavs');
let failed = 0;

// ------------------------------------------------------------- syntaxe 5.1
const toc = fs.readFileSync(path.join(ADDON, 'CraftFavs.toc'), 'utf8');
const files = toc.split(/\r?\n/).map(l => l.trim()).filter(l => l && !l.startsWith('#'));
for (const f of files) {
  const src = fs.readFileSync(path.join(ADDON, f), 'latin1');
  try {
    luaparse.parse(src, { luaVersion: '5.1', encodingMode: 'pseudo-latin1' });
  } catch (e) {
    failed++;
    console.log(`SYNTAXE ${f} : ${e.message}`);
  }
}
console.log(`syntaxe 5.1 : ${files.length} fichiers lus`);

// ------------------------------------------------------------- scenarios
function jsfn(L, name, fn) {
  lua.lua_pushjsfunction(L, fn);
  lua.lua_setglobal(L, to_luastring(name));
}

function runScenario(file) {
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);
  jsfn(L, 'readfile', (L) => {
    const p = to_jsstring(lauxlib.luaL_checkstring(L, 1));
    lua.lua_pushstring(L, fs.readFileSync(path.resolve(ROOT, p)));
    return 1;
  });
  jsfn(L, 'writefile', (L) => {
    const p = to_jsstring(lauxlib.luaL_checkstring(L, 1));
    const data = lauxlib.luaL_checkstring(L, 2);
    const out = path.resolve(ROOT, p);
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, Buffer.from(data));
    return 0;
  });
  const code = [
    `local f = assert(load(readfile("tools/stubs.lua"), "@stubs.lua")) f()`,
    `local t = assert(load(readfile(${JSON.stringify(path.relative(ROOT, file).replace(/\\/g, '/'))}), "@${path.basename(file)}")) t()`,
    `return Report()`,
  ].join('\n');
  if (lauxlib.luaL_loadstring(L, to_luastring(code)) !== lua.LUA_OK) {
    console.log(to_jsstring(lua.lua_tostring(L, -1)));
    return 1;
  }
  const st = lua.lua_pcall(L, 0, 1, 0);
  if (st !== lua.LUA_OK) {
    console.log(`ERREUR ${path.basename(file)} : ${to_jsstring(lua.lua_tostring(L, -1))}`);
    return 1;
  }
  return lua.lua_tointeger(L, -1);
}

const filter = process.argv[2];
const dir = path.join(TOOLS, 'tests');
for (const f of fs.readdirSync(dir).filter(n => n.endsWith('.lua')).sort()) {
  if (filter && !f.includes(filter)) continue;
  const n = runScenario(path.join(dir, f));
  failed += n;
  console.log(`${n === 0 ? 'OK  ' : 'ECHEC'} ${f}${n ? ` (${n})` : ''}`);
}
console.log(failed === 0 ? 'Tout passe.' : `${failed} echec(s).`);
process.exit(failed === 0 ? 0 : 1);
