// Post-install patch for the built app.asar.unpacked/out/main/worker-threads/
// worker-thread-entry-path.js resolver (applied from src_install). In the
// system-electron layout only the main process pins process.resourcesPath to
// the install dir (resources-path-override.cjs via --require), so worker
// entry lookups in other app processes (e.g. the usage stats UtilityProcess)
// resolve against the electron dist's resources dir and miss the asar
// ("Usage scan worker entry not found" -> "worker spawn failed"). Make the
// resolver existence-check the resourcesPath candidate and fall back to the
// module-relative path (the virtual asar dir), which is correct in every
// process that loads the app from app.asar.
//
// Usage: node worker-entry-resolver-patch.cjs <worker-thread-entry-path.js>
const fs=require("node:fs");
const p=process.argv[2];
if(!p){console.error("usage: worker-entry-resolver-patch.cjs <file>");process.exit(2)}
const s=fs.readFileSync(p,"utf8");
if(s.includes('require("node:fs").existsSync(')){console.log("already patched");process.exit(0)}
const re=/function (\w+)\((\w+),(\w+)\)\{return \2\.isPackaged&&\2\.resourcesPath\?\(0,(\w+)\.join\)\(\2\.resourcesPath,`app\.asar`,`out`,`main`,\3\):\(0,\4\.join\)\(\2\.moduleDir,\3\)\}/;
const m=s.match(re);
if(!m){console.error("worker entry resolver pattern not found");process.exit(1)}
const [,fn,a,b,jv]=m;
const rep=`function ${fn}(${a},${b}){if(${a}.isPackaged&&${a}.resourcesPath){const c=(0,${jv}.join)(${a}.resourcesPath,\`app.asar\`,\`out\`,\`main\`,${b});if(require("node:fs").existsSync(c))return c}return(0,${jv}.join)(${a}.moduleDir,${b})}`;
fs.writeFileSync(p,s.replace(m[0],rep));
console.log("patched",p);
