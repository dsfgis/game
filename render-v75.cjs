// Bind-pose review directly from GardenSkin. Front faces only, with the same vertex normals and colors as the game.
const {LuaFactory}=require('./.v74-tools/node_modules/wasmoon')
const fs=require('node:fs'),zlib=require('node:zlib')
const ids=['Husk','Torch','Frost','Loop','Puff','Boxer','Corn','Leaf']
const data=fs.readFileSync("src/GardenCast.luau","utf8")
const preload="function dofile()\n"+fs.readFileSync("src/PlantShape.luau","utf8")+"\nend\n"
const luaSrc=preload+"local function loadModel()\n"+fs.readFileSync("src/GardenSkin.luau","utf8")+"\nend\nlocal skin=loadModel()\n"+data.match(/local heights=\{[^}]+\}/)[0]+`
${data.match(/local presentation=\{[\s\S]*?\n\}/)[0]}
function mesh(id,court)
    local rows={}
    local faces,verts=0,0
    for _,g in ipairs(skin.build(id)) do
        local v,tri={},{}
        assert(#g.faces>0 and #g.faces<20000 and #g.points>2,g.name)
        verts,faces=verts+#g.points,faces+#g.faces
        local h=heights[id]
        local a=id=="Husk" and .293 or id=="Torch" and .061 or .144
        if g.joint=="foot" then h,a=0,0 end
        local s,c=math.sin(a),math.cos(a)
        local profile=presentation[id]
        local yaw,roll=0,0
        if court and g.joint~="foot" then yaw,roll=-profile[1],-profile[2] end
        local cy,sy,cr,sr=math.cos(yaw),math.sin(yaw),math.cos(roll),math.sin(roll)
        local function pose(x,y,z)
            x,y=x*c-y*s,y*c+x*s
            x,z=x*cy+z*sy,z*cy-x*sy
            return x,y*cr-z*sr,z*cr+y*sr
        end
        for i,p in ipairs(g.points) do
            local x,y,z,k,u,w,l=table.unpack(p)
            assert(math.abs(u*u+w*w+l*l-1)<1e-5)
            assert(k>=0 and k<=0xffffff)
            if court and g.joint=="armR" then x=x-.237 y=y-.124 end
            x,y,z=pose(x,y,z)
            u,w,l=pose(u,w,l)
            v[i]=string.format("[%.5f,%.5f,%.5f,%d,%.5f,%.5f,%.5f]",x,h+y,z,k,u,w,l)
        end
        -- Hard crystal edges use different vertex normals on opposite faces.
        local edges,position,vertex={},{},{}
        for i,p in ipairs(g.points) do
            local key=string.format("%.7f|%.7f|%.7f",p[1]+0,p[2]+0,p[3]+0)
            position[key]=position[key] or i
            vertex[i]=position[key]
        end
        for i,f in ipairs(g.faces) do
            local a,b,d=table.unpack(f)
            assert(a~=b and a~=d and b~=d and g.points[a] and g.points[b] and g.points[d])
            tri[i]=string.format("[%d,%d,%d]",a-1,b-1,d-1)
            for j=1,3 do
                local x,y=vertex[f[j]],vertex[f[j%3+1]]
                local ix=math.min(x,y)*65536+math.max(x,y)
                edges[ix]=(edges[ix] or 0)+(x>y and 1 or -1)
            end
        end
        local open=0
        for _,n in pairs(edges) do if n~=0 then open=open+1 end end
        assert(open==0,g.name..' has '..open..' unpaired edges')
        rows[#rows+1]='{"name":"'..g.name..'","joint":"'..g.joint..'","open":'..open..',"v":['..table.concat(v,",")..'],"f":['..table.concat(tri,",")..']}'
    end
    return '{"id":"'..id..'","points":'..verts..',"faces":'..faces..',"parts":['..table.concat(rows,",")..']}'
end`
const mul=(a,t)=>a.map(v=>v*t), add=(a,b)=>a.map((x,i)=>x+b[i]),sub=(a,b)=>add(a,mul(b,-1))
const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],unit=a=>mul(a,1/Math.sqrt(dot(a,a)))
const cross=([a,b,c],[d,e,f])=>[b*f-c*e,c*d-a*f,a*e-b*d]
function reviewGrid(cols=4,rows=2,size=368) {
const K=2,T=size*K,W=T*cols,H=T*rows
const buf=Buffer.alloc(W*H*3),depth=new Float32Array(W*H).fill(-1e4)
const base=[0,.18,1]
function preview(model,index,angle,view={}){
 const sx=index%cols*T,sy=Math.floor(index/cols)*T
 const f=[.433,.63,1.03,1.03,1.03,1.77,1.03,1.03][index]
 const eye=unit(view.eye||(angle==='court'?[0,.726,.69]:angle==='reverse'?[1,.45,-.973]:angle==='side'?base:
                 angle==='front'?[1,.3,.1]:[f,index===0?.31:.395,1]))
 const right=unit(cross([0,1,0],eye)),up=cross(eye,right)
 const light=unit([.072,.878,.623]),half=unit(add(eye,light))
 const scale=T/(view.span||[5.72,4.992,4.882,4.647,3.855,5.38,5.893,5.893][index])
 const cent=view.center||[index===0?-.16:index>=6?-.711:0,index===4?1.21:1.813,0]
 const project=v=>[T/2+dot(v,right)*scale,T/2-dot(v,up)*scale,dot(v,eye)*scale]
 const foot=project(sub([0,0,0],cent))
 const fx=model.parts.some(p=>p.alpha!==undefined) && new Uint8Array(W*H)
 if(view.backdrop) view.backdrop(buf,depth,T,foot,scale)
 else for(let y=0;y<T;y++)for(let x=0;x<T;x++){
    const shade=Math.exp(-(((x-foot[0])/scale)**2)/1.5-((y-foot[1])/scale)**2/(angle==='court'?.84:.057))
    let c=1-.058*y/T-.195*shade
    const p=((sy+y)*W+sx+x)*3
    buf[p]=231*c;buf[p+1]=241*c;buf[p+2]=207*c
 }
 for(const part of model.parts){
    if(part.joint==='flame'||part.joint==='butter')continue
    const vertices=part.v.map(v=>{
        const k=v[3],normal=v.slice(4)
        const l=.808+.256*Math.max(-.44,dot(normal,light))+.035*dot(normal,eye)
        const spec=13*Math.pow(Math.max(0,dot(normal,half)),29)
        const color=[k>>16,(k>>8)&255,k&255].map(c=>Math.min(255,c*l+spec))
        return [...project(sub(v.slice(0,3),cent)),...color]
    })
    for(const [i,j,k] of part.f) {
      const a=vertices[i],b=vertices[j],c=vertices[k]
      const dx=b[0]-a[0],dy=b[1]-a[1],ex=c[0]-a[0],ey=c[1]-a[1]
      const det=dx*ey-ex*dy
      if(det>=-.000000001) continue
      const x0=Math.max(0,Math.ceil(Math.min(a[0],b[0],c[0]))),x1=Math.min(T-1,Math.max(a[0],b[0],c[0]))
      const y0=Math.max(0,Math.ceil(Math.min(a[1],b[1],c[1]))),y1=Math.min(T-1,Math.max(a[1],b[1],c[1]))
      for(let y=y0;y<=y1;y++)for(let x=x0;x<=x1;x++){
        const u=((x-a[0])*ey-(y-a[1])*ex)/det,v=((y-a[1])*dx-(x-a[0])*dy)/det,w=1-u-v
        if(Math.min(u,v,w)<-1e-6)continue
        const d=w*a[2]+u*b[2]+v*c[2],p=(y+sy)*W+sx+x
        if(d<depth[p])continue
        depth[p]=d
        if(fx)fx[p]=part.alpha!==undefined?1:0
        for(let n=0;n<3;n++){
            const pixel=w*a[3+n]+u*b[3+n]+v*c[3+n]
            buf[p*3+n]=part.alpha ? pixel*(1-part.alpha)+buf[p*3+n]*part.alpha : pixel
        }
      }
    }
 }
 for(let y=6;y<T-6;y++)for(let x=6;x<T-6;x++){
    const p=(sy+y)*W+sx+x
    if(fx && fx[p])continue
    let sum=0
    for(const d of [-4,4,-4*W,4*W,-3*W+3,3*W+3,-3*W-3,3*W-3])if(depth[p+d]>depth[p]+14&&!(fx&&fx[p+d]))sum++
    if(sum>0)for(let ch=0;ch<3;ch++){
        const a=depth[p]<-1e3?.912:Math.min(.356,sum*.087)
        buf[p*3+ch]=buf[p*3+ch]*(1-a)+[33,53,37][ch]*a
    }
 }
}
function png(filename){
  const out=Buffer.alloc((W/K*3+1)*H/K)
  let i=0
  for(let y=0;y<H;y+=K){
    out[i++]=0
    for(let x=0;x<W;x+=K)for(let c=0;c<3;c++){
       let sum=0
       for(let u=0;u<K;u++)for(let v=0;v<K;v++)sum+=buf[((y+v)*W+x+u)*3+c]
       out[i++]=Math.round(sum/K/K)
    }
  }
  const num=v=>{const b=Buffer.alloc(4);b.writeUInt32BE(v>>>0);return b}
  function chunk(id,data){
    const b=Buffer.concat([Buffer.from(id),data])
    return Buffer.concat([num(data.length),b,num(zlib.crc32(b))])
  }
  fs.writeFileSync(filename,Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),
    chunk("IHDR",Buffer.concat([num(W/K),num(H/K),Buffer.from([8,2,0,0,0])])),
    chunk("IDAT",zlib.deflateSync(out)),chunk("IEND",Buffer.alloc(0))]))
}
return {preview,png,pixels:buf}
}
module.exports=reviewGrid
if(require.main===module) (async()=>{
 const angle=process.argv[2]||'cast'
 const {preview,png}=reviewGrid()
 const lua=await new LuaFactory().createEngine()
 await lua.doString(luaSrc)
 const models=[]
 for (const [index,k] of ids.entries()){
    const model=JSON.parse(await lua.doString('return mesh("'+k+'",'+(angle==='court')+')'))
    console.log(k,model.points,model.faces,model.parts.length,model.parts.filter(m=>m.open).map(m=>m.name+':'+m.open))
    models.push(model)
    preview(model,index,angle)
 }
 lua.global.close()
 png('V75-'+angle+'.png')
 if(angle==='cast')fs.writeFileSync('.v74-tools/cast75.json',JSON.stringify(models))
})().catch(e=>{console.error(e);process.exitCode=1})
