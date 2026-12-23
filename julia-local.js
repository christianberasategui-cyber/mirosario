// Julia lee, en el mismo dispositivo, los textos que carga cada persona.
// El texto se queda acá: de internet solo se bajan (una vez) el modelo de voz y las herramientas.
const CDN='https://cdn.jsdelivr.net/npm/';
const ORT=CDN+'onnxruntime-web@1.31.1/dist/';
const PIP=CDN+'@diffusionstudio/piper-wasm@1.0.0/build/piper_phonemize';
const PJS=CDN+'@diffusionstudio/vits-web@1.0.3/dist/piper-DeOu3H9E.js';
const VOZ='https://huggingface.co/PabloLXX/piper-voice-es-ar-Julia-piper/resolve/main/es_Julia.onnx';
const avisa=m=>postMessage(m);
let listo=null;
// baja un archivo mostrando el avance y lo guarda para la próxima vez
async function traer(url,peso,previo,total){
  let c=null;try{c=await caches.open('mi-rosario-julia');const g=await c.match(url);if(g)return new Uint8Array(await g.arrayBuffer())}catch(e){}
  const r=await fetch(url);if(!r.ok)throw new Error('descarga '+r.status);
  const lec=r.body.getReader(),p=[];let n=0;
  for(;;){const {done,value}=await lec.read();if(done)break;p.push(value);n+=value.length;avisa({baja:Math.min(99,Math.round((previo+Math.min(n,peso))/total*100))})}
  const b=new Blob(p);try{if(c)await c.put(url,new Response(b))}catch(e){}
  return new Uint8Array(await b.arrayBuffer());
}
async function preparar(){
  const M=1e6,total=82.5*M;
  const wasm=await traer(PIP+'.wasm',.6*M,0,total),data=await traer(PIP+'.data',18.1*M,.6*M,total),modelo=await traer(VOZ,63.5*M,18.7*M,total);
  avisa({baja:100});
  const ort=await import(ORT+'ort.wasm.min.mjs');ort.env.wasm.numThreads=1;ort.env.wasm.wasmPaths=ORT;
  const {createPiperPhonemize}=await import(PJS);
  const ses=await ort.InferenceSession.create(modelo,{executionProviders:['wasm']});
  const uw=URL.createObjectURL(new Blob([wasm],{type:'application/wasm'})),ud=URL.createObjectURL(new Blob([data]));
  const sonidos=t=>new Promise((ok,mal)=>{createPiperPhonemize({print:l=>{try{ok(JSON.parse(l).phoneme_ids)}catch(e){mal(e)}},printErr:l=>mal(new Error(l)),locateFile:f=>f.endsWith('.wasm')?uw:f.endsWith('.data')?ud:f})
    .then(m=>m.callMain(['-l','es','--input',JSON.stringify([{text:t}]),'--espeak_data','/espeak-ng-data'])).catch(mal)});
  return {ort,ses,sonidos};
}
// una toma por oración; las muy cortas van con la siguiente
const oraciones=t=>{const o=[];for(const s of (t.match(/[^.!?…]+[.!?…]+[»”")\]]*|[^.!?…]+$/g)||[t])){const x=s.trim();if(!/[\p{L}\p{N}]/u.test(x))continue;if(o.length&&o[o.length-1].length<25)o[o.length-1]+=' '+x;else o.push(x)}return o};
const HZ=22050;
async function leer(t){
  const {ort,ses,sonidos}=listo||(listo=await preparar());
  const T=[];
  for(const s of oraciones(t)){
    const ids=await sonidos(s.replace(/[«»“”"]/g,'').replace(/\s*[—–]\s*/g,', '));
    const r=await ses.run({input:new ort.Tensor('int64',BigInt64Array.from(ids.map(BigInt)),[1,ids.length]),input_lengths:new ort.Tensor('int64',BigInt64Array.from([BigInt(ids.length)]),[1]),scales:new ort.Tensor('float32',Float32Array.from([.55,1,.7]),[3])});
    T.push(r[ses.outputNames[0]].data,new Float32Array(Math.round(.3*HZ)));
  }
  const n=T.reduce((a,x)=>a+x.length,0),z=new Float32Array(n);let k=0,e=0;for(const x of T){z.set(x,k);k+=x.length}
  for(const v of z)e+=v*v;const g=n?.15/Math.max(1e-4,Math.sqrt(e/n)):1;
  const b=new ArrayBuffer(44+n*2),d=new DataView(b),w=(p,s)=>[...s].forEach((c,i)=>d.setUint8(p+i,c.charCodeAt(0)));
  w(0,'RIFF');d.setUint32(4,36+n*2,true);w(8,'WAVEfmt ');d.setUint32(16,16,true);d.setUint16(20,1,true);d.setUint16(22,1,true);d.setUint32(24,HZ,true);d.setUint32(28,HZ*2,true);d.setUint16(32,2,true);d.setUint16(34,16,true);w(36,'data');d.setUint32(40,n*2,true);
  for(let i=0;i<n;i++)d.setInt16(44+i*2,Math.max(-.97,Math.min(.97,z[i]*g))*32767,true);
  return new Blob([b],{type:'audio/wav'});
}
onmessage=async e=>{const {id,t}=e.data;try{avisa({id,wav:await leer(t)})}catch(x){avisa({id,error:String(x&&x.message||x)})}};
