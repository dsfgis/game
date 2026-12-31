-- Eight hand-shaped animation frames per element. These are local textures:
-- one shared atlas per style, no downloads, image edits or uploads during play.
local assets=game:GetService("AssetService")
local V2=Vector2.new
local sin,cos,abs,min,max,clamp=math.sin,math.cos,math.abs,math.min,math.max,math.clamp
local function smooth(x)
    x=clamp(x,0,1)
    return x*x*(3-2*x)
end
local function pixel(buf,index,r,g,b,a)
    index*=4
    buffer.writeu8(buf,index,clamp(r+.5,0,255))
    buffer.writeu8(buf,index+1,clamp(g+.5,0,255))
    buffer.writeu8(buf,index+2,clamp(b+.5,0,255))
    buffer.writeu8(buf,index+3,clamp(a*255+.5,0,255))
end
-- u increases downstream. Combine a moving flame front with narrow folded
-- tongues. The outer coloured envelope is wider and slower than the core.
local function fire(u,y,phase,blue)
    local l=1-u
    local q=phase*(blue and 1 or 2)
    local bend=sin(12.4*u-q)*.074+cos(31*u-2*q)*.031
    y-=u*bend
    local v=abs(y)
    local side=y<0 and -1 or 1
    local roll=6.283*(blue and 3.15 or 2.66)*u-q+side*.87-5.3*v
    local billow=sin(roll)*.082+sin(roll*2.0+3.71*v+side)*.027
    local torn=sin(u*31.7-3*phase+side*2.14+v*16.8)*.046
    local rate=.55+.44*sin(u*10+phase+side)
    local radius=.472-.247*u-.152*u*u+(.4+.75*u)*billow+torn*u
    local h=radius-v
    local edge=smooth(.54+12*h)
    local plume=smooth(.5+(h+.12)*2.72)
    local split=sin(roll-1.44+v*10.6)*.079+sin(v*26+phase-11*u)*.035
    local pocket=smooth(.54+.59*cos(roll+1.8*side+v*12))*smooth((u-.22)*2.4)
    local inner=.29-.203*u-.15*u*u-v+split*(.53+u)+.5*billow-.095*pocket
    local streak=smooth(.53+15.7*inner)
    local white=smooth(.69+9.45*inner)*(.99-.46*pocket)
    local curl=smooth(.84-23*abs(h-.057))*rate
    local hot=clamp(.045+.78*white+.194*streak+.64*curl,0,1)
    local fade=smooth((l+.43*billow)/.408)
    local opacity=(.44*plume+.43*edge+.235*white)*fade*(1-.22*pocket)
    -- Broken bright flecks evaporate inside the taper. They never leave the wake.
    local fleck=smooth((sin(roll*2+side+9*v+phase)+cos(46*v-3.7*u)-1.42)*3)
        *smooth((u-.38)*6)*smooth((.49-v)*6)*smooth(l*8)
    hot=max(hot,fleck)
    opacity=max(opacity,fleck*.86)
    if blue then
        return 18+hot*222,106+hot*148+18*plume,231+24*plume,opacity
    end
    return 255,100+141*hot+28*plume,4+230*hot^1.73,opacity
end
local function frost(u,y,phase)
    local v=abs(y)
    local l=1-u
    local band=.37*l+.025
    local frost=smooth(1.08-v/(.46+.23*l))*smooth(l*1.67)
    local facets=smooth(1+(band-v)*24)
    local point=abs(y-.012*cos(phase-6*u))+.18*u-.149
    local ink=smooth(.56-46*point)*smooth((l-.13)*8)
    local glint=smooth(.74-33*abs(point-.034))
    local line1=abs(y-.201+.113*u)
    local line2=abs(y+.312-.213*u)
    local streak=smooth(.85-min(line1,line2)*24)*smooth(2.3*l)
    local peak=max(glint,streak)*(.91+.09*sin(phase-u*9))
    local col=max(frost*.42,peak)
    local alpha=max(.64*frost,.5*facets,.88*peak,.67*ink)
    return 59+172*col-58*ink,196+63*col-117*ink,240+18*col-51*ink,alpha*smooth(l*5)
end
local function mist(u,y,phase)
    local l=1-u
    local w=sin(14*u-phase+y*4)+.43*cos(22*u-2*phase-6*y)
    local f=abs(y+.049*u*w)
    local width=.56+.13*u+.086*w
    local veil=smooth(1-f/width)
    local centre=smooth(1-f/(.34+.05*w))
    local warm=centre*(.89-.51*u)
    return 154+85*warm,213+37*warm,47+105*warm,
        (.65*veil+.26*centre)*smooth(l*1.35)*(.94+.06*w)
end
-- Reuse a single 2-frame row. Even under memory pressure the smaller
-- atlas retains all eight frames, all masks and the same colour ramps.
local function paint(k,compact)
    local W,H=compact and 64 or 128,compact and 28 or 56
    local width=W*2
    local pixels=buffer.create(width*H*4)
    local img=assert(assets:CreateEditableImage({Size=V2(width,H*5)}),"element atlas budget")
    for frame=0,7 do
        local phase=frame*math.pi*.25
        local ox=frame%2*W
        for j=1,H-2 do
            local y=(j+.5)*2/H-1
            for i=1,W-2 do
                local u=1-(i+.5)/W
                local r,g,b,a
                if k.flame then r,g,b,a=fire(u,y,phase,k.id=="blue")
                elseif k.ice then r,g,b,a=frost(u,y,phase)
                else r,g,b,a=mist(u,y,phase) end
                pixel(pixels,j*width+ox+i,r,g,b,a*smooth(u*19)*smooth((1-u)*22))
            end
        end
        if frame%2==1 then
            img:WritePixelsBuffer(V2(0,math.floor(frame/2)*H),V2(width,H),pixels)
        end
        -- Spread startup over several frames even on low-end devices.
        task.wait()
    end
    buffer.fill(pixels,0,0)
    -- Two radial masks in the bottom row. The halo stays behind the opaque
    -- mesh, the brighter narrow rim keeps a dark central silhouette readable.
    for j=1,H-2 do
        local y=(j+.5)*2/H-1
        for i=1,H-2 do
            local x=(i+.5)*2/H-1
            local r=math.sqrt(x*x+y*y)
            local mistAlpha=smooth((1-r)*1.48)^1.8
            local rim=smooth((r-.46)/.26)*smooth((1-r)/.34)
            pixel(pixels,j*width+i,255,255,255,mistAlpha)
            pixel(pixels,j*width+i+H,255,255,255,rim)
            -- A soft reflection from the hot wake follows the rear hemisphere.
            local lens=smooth((1-r)*4.83)
            local rear=math.exp(-((x+.31)^2*3.24+(y+.13)^2*2.82))
            local core=math.exp(-((x+.37)^2*6+(y+.08)^2*6.8))
            local cool=k.id=="blue"
            local warm=k.id=="flame"
            pixel(pixels,j*width+i+2*H,warm and 255 or 146+104*core,
                warm and 198+51*core or 219+28*core,warm and 90+132*core or 255,
                lens*rear*(cool and .87 or .92))
        end
    end
    img:WritePixelsBuffer(V2(0,H*4),V2(width,H),pixels)
    k.atlas={image=img,content=Content.fromObject(img),width=W,height=H}
end
local Paint={bake=paint}
function Paint.make(k,anchor,preview,layer)
    local face=Instance.new("ImageLabel")
    face.Name,face.BackgroundTransparency,face.Visible=layer,1,false
    face.AnchorPoint=V2(.5,.5)
    face.Position=UDim2.fromScale(.5,.5)
    face.Size=UDim2.fromScale(1,1)
    local obj={style=k,face=face,layer=layer}
    if layer=="Rim" then face.ImageColor3=k.white
    elseif layer=="Halo" then face.ImageColor3=k.lime end
    if preview then
        face.Parent=preview
    else
        local gui=Instance.new("BillboardGui")
        gui.Name,gui.Adornee,gui.LightInfluence="Twin"..layer,anchor,0
        gui.AlwaysOnTop,gui.Enabled=false,false
        face.Parent,gui.Parent=gui,anchor
        obj.gui=gui
    end
    return obj
end
function Paint.show(obj,w,h,angle,weight,frame,x,y)
    local atlas=obj.style.atlas
    local on=atlas~=nil and weight>.003 and w>0 and h>0
    local face=obj.face
    if on~=obj.on then
        obj.on=on
        face.Visible=on
        if obj.gui then obj.gui.Enabled=on end
    end
    if not on then return end
    if not obj.ready then
        obj.ready=true
        local H=atlas.height
        face.ImageContent=atlas.content
        if obj.layer=="Wake" then
            face.ImageRectSize=V2(atlas.width,H)
        else
            face.ImageRectSize=V2(H,H)
            face.ImageRectOffset=V2(obj.layer=="Rim" and H or obj.layer=="Reflection" and H*2 or 0,H*4)
        end
    end
    if frame and frame~=obj.frame then
        obj.frame=frame
        face.ImageRectOffset=V2(frame%2*atlas.width,math.floor(frame/2)*atlas.height)
    end
    if obj.gui then
        -- Keep a square canvas to avoid clipping the corners of oblique trails.
        local canvas=math.sqrt(w*w+h*h)
        obj.gui.Size=UDim2.fromScale(canvas,canvas)
        face.Size=UDim2.fromScale(w/canvas,h/canvas)
    else
        face.Position=UDim2.fromScale(x,y)
        face.Size=UDim2.fromScale(w,h)
    end
    face.Rotation=-math.deg(angle)
    face.ImageTransparency=1-clamp(weight,0,1)
end
return Paint
