const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const root=path.resolve('package');
http.createServer((req,res)=>{
  if(req.url==='/phase') return res.end(fs.readFileSync('phase.txt','utf8').trim());
  if(req.url==='/report'){
    let msg='';req.on('data',chunk=>msg+=chunk);
    req.on('end',()=>{if(msg.length<900)fs.appendFileSync('results.log',msg+'\n');res.end()});
    return;
  }
  const f=path.resolve(root,'.'+new URL(req.url,'http://127.0.0.1').pathname);
  if(!f.startsWith(root+path.sep)||!fs.existsSync(f)||!fs.statSync(f).isFile()){res.writeHead(404);return res.end()}
  res.setHeader('Content-Type',({'.css':'text/css','.js':'text/javascript','.html':'text/html'})[path.extname(f)]||'application/octet-stream');
  res.end(fs.readFileSync(f));
}).listen(8329,'127.0.0.1');
