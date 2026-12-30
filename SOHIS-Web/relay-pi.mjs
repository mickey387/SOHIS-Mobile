import {createServer} from "node:http";
import {DatabaseSync,backup} from "node:sqlite";
import {readFileSync,existsSync,mkdirSync,renameSync,statSync} from "node:fs";
import {join,resolve,extname,sep} from "node:path";
import {fileURLToPath} from "node:url";
import worker from "./worker.js";
const here=fileURLToPath(new URL(".",import.meta.url));
const port=Number(process.env.SOHIS_PORT||8788), bind=process.env.SOHIS_BIND||"127.0.0.1";
const admin=process.env.SOHIS_PAIR_ADMIN||"";
if(admin.length<24)throw Error("Ustaw SOHIS_PAIR_ADMIN (minimum 24 znaki).");
const dir=resolve(process.env.SOHIS_DATA_DIR||"./data");mkdirSync(dir,{recursive:true,mode:0o700});
const sql=new DatabaseSync(join(dir,"relay.sqlite"));sql.exec("PRAGMA journal_mode=WAL; PRAGMA busy_timeout=5000;");sql.exec(readFileSync(join(here,"schema.sql"),"utf8"));
const stmt=(q,a=[])=>({bind:(...x)=>stmt(q,x),first:async()=>sql.prepare(q).get(...a)??null,all:async()=>({results:sql.prepare(q).all(...a)}),run:async()=>({meta:{changes:Number(sql.prepare(q).run(...a).changes)}}),execute:()=>sql.prepare(q).run(...a)});
const root=resolve(here,"app"),types={".html":"text/html; charset=utf-8",".js":"text/javascript; charset=utf-8",".css":"text/css; charset=utf-8",".png":"image/png",".svg":"image/svg+xml",".webmanifest":"application/manifest+json"};
const assets={async fetch(r){const p=new URL(r.url).pathname;const f=resolve(root,"."+ (p==="/" ? "/index.html":p));if(!f.startsWith(root+sep)||!existsSync(f)||!statSync(f).isFile())return new Response("Nie znaleziono.",{status:404});return new Response(readFileSync(f),{headers:{"content-type":types[extname(f)]||"application/octet-stream"}})}};
const env={DB:{prepare:q=>stmt(q),batch:async list=>{sql.exec("BEGIN IMMEDIATE");try{const results=list.map(s=>s.execute());sql.exec("COMMIT");return results}catch(e){sql.exec("ROLLBACK");throw e}}},ASSETS:assets,PAIR_ADMIN:admin};
let queue=Promise.resolve();
const server=createServer(async(q,s)=>{try{
 const chunks=[];let size=0;for await(const c of q){size+=c.length;if(size>262144){s.writeHead(413);s.end();return}chunks.push(c)}
 const r=new Request("http://localhost:"+port+q.url,{method:q.method,headers:q.headers,body:chunks.length?Buffer.concat(chunks):undefined});
 const run=queue.then(()=>worker.fetch(r,env));queue=run.catch(()=>{});const out=await run;
 s.writeHead(out.status,Object.fromEntries(out.headers));s.end(Buffer.from(await out.arrayBuffer()));
 }catch{if(!s.headersSent)s.writeHead(500);s.end("Błąd węzła.");}});server.requestTimeout=20000;server.listen(port,bind,()=>console.log("SOHIS relay: "+bind+":"+port));
let backupBusy=false;async function copyToNas(){const folder=process.env.SOHIS_NAS_BACKUP_DIR;if(!folder||backupBusy)return;backupBusy=true;
 try{const dest=resolve(folder);if(!existsSync(dest)||!statSync(dest).isDirectory())throw Error("Katalog NAS nie jest dostępny");const temp=join(dest,"sohis-relay.next.sqlite"),final=join(dest,"sohis-relay.sqlite");await backup(sql,temp);renameSync(temp,final);console.log("Zapisano szyfrowany stan węzła w NAS.");}catch(e){console.error("Kopia NAS: "+e.message)}finally{backupBusy=false}}
if(process.env.SOHIS_NAS_BACKUP_DIR){setInterval(copyToNas,60000).unref();void copyToNas()}
