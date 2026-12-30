import {spawn} from "node:child_process";import {fileURLToPath} from "node:url";
import {mkdtempSync,mkdirSync,existsSync,readFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {once} from "node:events";
import {createHash,randomBytes,hkdfSync,createCipheriv,createDecipheriv} from "node:crypto";
import {DatabaseSync} from "node:sqlite";
import assert from "node:assert/strict";
const folder=mkdtempSync(join(tmpdir(),"sohis-test-")),data=join(folder,"data"),nas=join(folder,"nas");mkdirSync(nas);
const port=32000+Math.floor(Math.random()*20000),base="http://127.0.0.1:"+port,admin=randomBytes(32).toString("base64url");
const master=randomBytes(32), derive=part=>Buffer.from(hkdfSync("sha256",master,Buffer.alloc(32),"sohis/v1/"+part,32)),pc=derive("pc").toString("base64url"),phone=derive("phone").toString("base64url"),hash=x=>createHash("sha256").update(x).digest("hex");
function seal(about,val){const iv=randomBytes(12),cipher=createCipheriv("aes-256-gcm",derive("box"),iv);cipher.setAAD(Buffer.from(about));return Buffer.concat([iv,cipher.update(JSON.stringify(val)),cipher.final(),cipher.getAuthTag()]).toString("base64url")}
function open(about,val){const raw=Buffer.from(val,"base64url"),d=createDecipheriv("aes-256-gcm",derive("box"),raw.subarray(0,12));d.setAAD(Buffer.from(about));d.setAuthTag(raw.subarray(-16));return JSON.parse(Buffer.concat([d.update(raw.subarray(12,-16)),d.final()]))}
async function call(route,token,method="GET",body){return fetch(base+route,{method,headers:{authorization:"Bearer "+token,"content-type":"application/json"},body:body===undefined?undefined:JSON.stringify(body)})}
async function start(){let p=spawn(process.execPath,[fileURLToPath(new URL("../SOHIS-Web/relay-pi.mjs",import.meta.url))],{env:{...process.env,SOHIS_PORT:String(port),SOHIS_DATA_DIR:data,SOHIS_NAS_BACKUP_DIR:nas,SOHIS_PAIR_ADMIN:admin},stdio:["ignore","pipe","inherit"]});await new Promise((ok,no)=>{const timeout=setTimeout(()=>no(Error("Server timeout")),10000);p.stdout.on("data",b=>{if(b.toString().includes("SOHIS relay:")){clearTimeout(timeout);ok()}});p.once("exit",()=>no(Error("server exited")))});return p}
let p=await start();
try{
 assert.equal((await call("/v1/pair","wrong","POST",{pcHash:hash(pc),phoneHash:hash(phone)})).status,401);
 assert.equal((await call("/v1/pair",admin,"POST",{pcHash:hash(pc),phoneHash:hash(phone)})).status,200);
 const snapshot={at:Date.now(),lead:"Test",status:"online",phoneHistory:["Gotowe"]};const seq=Date.now();
 assert.equal((await call("/v1/snapshot",pc,"PUT",{seq,box:seal("snapshot:"+seq,snapshot)})).status,200);
 const r=await (await call("/v1/snapshot",phone)).json();assert.deepEqual(open("snapshot:"+r.seq,r.box),snapshot);
 assert.equal((await call("/v1/snapshot",randomBytes(32).toString("base64url"))).status,401);
 const id="test-message-2020",payload={kind:"task",text:"Test NAS",at:Date.now()};
 assert.equal((await call("/v1/inbox",phone,"POST",{id,box:seal("inbox:"+id,payload)})).status,200);
 let items=(await (await call("/v1/inbox",pc)).json()).items;assert.deepEqual(open("inbox:"+items[0].id,items[0].box),payload);
 p.kill();await once(p,"exit");p=await start();
 items=(await (await call("/v1/inbox",pc)).json()).items;assert.equal(items.length,1);assert.equal((await call("/v1/snapshot",phone)).status,200);
 for(let i=0;i<30&&!existsSync(join(nas,"sohis-relay.sqlite"));i++)await new Promise(r=>setTimeout(r,100));
 assert.ok(existsSync(join(nas,"sohis-relay.sqlite")));
 await new Promise(r=>setTimeout(r,300));
 let db=new DatabaseSync(join(nas,"sohis-relay.sqlite"),{readOnly:true});assert.equal(db.prepare("SELECT count(*) n FROM snapshot").get().n,1);assert.equal(db.prepare("SELECT count(*) n FROM inbox").get().n,1);db.close();
 assert.equal((await call("/v1/inbox/"+id,pc,"DELETE")).status,200);assert.equal((await call("/v1/inbox",phone)).status,403);
 assert.equal((await fetch(base+"/")).status,200);
 console.log("PASS autoryzacja, szyfrowanie, snapshot, kolejka, trwałość po restarcie, kopia NAS, PWA.");
}finally{p.kill();await once(p,"exit")}
