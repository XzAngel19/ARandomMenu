#!/usr/bin/env python3
"""The modules that change only your own view, comfort or performance.

Each block runs the real module source against small mocks: FieldOfView,
Fullbright, CameraZoom, AnimationPlayer and RejoinServer. The Optimizer presets
run in the booted menu, because they go through its real switches.
"""
import os
import subprocess
import tempfile
from pathlib import Path
import audit_menu

ROOT = Path(__file__).resolve().parents[1]


def module(path: str) -> str:
    return '(function()\n' + (ROOT / 'src/games/universal' / path).read_text(encoding='utf-8') + '\nend)()'


script = r'''
local function near(a,b,m) assert(math.abs(a-b)<1e-6,(m or 'near')..': '..tostring(a)..' ~= '..tostring(b)) end
local function signal()
 local s={list={}}
 function s:Connect(fn) local c={fn=fn};s.list[c]=true;function c:Disconnect() s.list[c]=nil end;return c end
 function s:Fire(...) local copy={};for c in pairs(s.list) do table.insert(copy,c) end;for _,c in ipairs(copy) do c.fn(...) end end
 function s:Count() local n=0;for _ in pairs(s.list) do n+=1 end;return n end
 return s
end
local Color3={fromRGB=function(r,g,b) return {r=r,g=g,b=b} end}
local Enum=setmetatable({},{__index=function(t,k) local e=setmetatable({},{__index=function(_,n) return n end});t[k]=e;return e end})
local host={featureConnections={},notes={}}
local jobs={}
host.TaskManager={Connect=function(_,fn) local c={fn=fn};jobs[c]=true;function c:Disconnect() jobs[c]=nil end;return c end}
local function frame(dt) for c in pairs(table.clone(jobs)) do c.fn(dt) end end
function host.disconnectFeatureConnection(k) local c=host.featureConnections[k];if c then c:Disconnect();host.featureConnections[k]=nil end end
host.notify=function(m) table.insert(host.notes,m) end
host.cloneReference=function(x) return x end
local features={}
function host.createUniversalFeature(name,_,_,toggle,config)
 local f={name=name,enabled=false,configKey=config.configKey,rows={}}
 function f:SetStatus(v) self.status=v;self.writes=(self.writes or 0)+1 end
 function f:set(on) self.enabled=on;toggle(on) end
 features[name]=f;return f
end
function host.addNumberOption(f,name,_,_,_,fn) f.rows[name]=fn end
function host.addToggleOption(f,name,_,fn) f.rows[name]=fn end
local cards={}
local function category()
 return {CreateModule=function(_,d)
  local card={Options={},Enabled=false,Cleanup={},definition=d}
  local function add(self,o)
   local option={Value=o.Default,definition=o}
   function option:Set(v) self.Value=v;if o.Function then o.Function(v) end end
   function option:Refresh() end
   self.Options[o.Name]=option;return option
  end
  card.CreateSlider,card.CreateToggle,card.CreateTextBox,card.CreateButton=add,add,add,add
  function card:CreateList(o)
   local option=add(self,o);option.selected={}
   function option:Set(name,on)
    if o.Single and on then table.clear(option.selected) end
    option.selected[name]=on or nil
    local names={};for n in pairs(option.selected) do table.insert(names,n) end
    o.Function(option.selected,names)
   end
   return option
  end
  function card:SetStatus(v) self.status=v end
  function card:Notify(v) table.insert(host.notes,v) end
  function card:Clean(x) table.insert(self.Cleanup,x);return x end
  function card:Event(s,fn) return self:Clean(s:Connect(fn)) end
  function card:Loop(fn) self.loop=fn;return self:Clean(function() self.loop=nil end) end
  function card:Render(fn) return self:Clean(host.TaskManager:Connect(fn)) end
  function card:Toggle(on)
   if self.Enabled==on then return end
   self.Enabled=on
   if not on then
    local items=self.Cleanup;self.Cleanup={}
    for i=#items,1,-1 do if type(items[i])=='function' then items[i]() else items[i]:Disconnect() end end
   end
   d.Function(on)
  end
  cards[d.Name]=card;return card
 end}
end
local framework={Categories={Render=category(),World=category(),Visuals=category()}}
local queue={}
local task={defer=function(fn) table.insert(queue,fn) end,spawn=function(fn) fn() end,wait=function() end}
local function flush() while #queue>0 do table.remove(queue,1)() end end

---------------------------------------------------------------- FieldOfView
do
 local camera={FieldOfView=70};host.workspace={CurrentCamera=camera}
 local value
 local services={fovOwnership={set=function(_,v) value=v end,apply=function(c) if value then c.FieldOfView=value end end}}
 local M='''+module('Render/FieldOfView.lua')+r'''
 M.init({host=host,services=services});local f=features.FieldOfView
 f:set(true);frame(1/60)
 assert(camera.FieldOfView>70 and camera.FieldOfView<80,'the first frame glides: '..camera.FieldOfView)
 for _=1,120 do frame(1/60) end;assert(camera.FieldOfView==90,'it lands exactly on the value')
 f.rows['Smooth change'](false);f.rows['Field of view'](40);frame(1/60);assert(camera.FieldOfView==40,'smoothing off jumps')
 f:set(false);assert(value==nil and next(jobs)==nil,'off releases the field of view')
 M.destroy()
end

---------------------------------------------------------------- Fullbright
do
 local function atmosphere() return {Density=.4,Haze=2,IsA=function(_,c) return c=='Atmosphere' end} end
 local first=atmosphere()
 local lighting={Brightness=2,GlobalShadows=true,FogEnd=500,Ambient='a',OutdoorAmbient='b',ClockTime=7,ChildAdded=signal()}
 function lighting:GetChildren() return {first} end
 host.Lighting=lighting
 local M='''+module('Render/Fullbright.lua')+r'''
 local card=M.init({host=host,framework=framework});card:Toggle(true)
 assert(first.Density==0 and first.Haze==0 and lighting.FogEnd==100000,'haze and classic fog are cleared')
 local late=atmosphere();lighting.ChildAdded:Fire(late);card.loop(.1);assert(late.Density==0,'a map loaded later is cleared too')
 first.Density=.7;card.loop(.1);assert(first.Density==0)
 card.Options['Remove fog']:Set(false);card.loop(.1)
 near(first.Density,.7,'the newest game value comes back');assert(late.Density==.4 and lighting.FogEnd==500)
 card.Options['Remove fog']:Set(true);card.loop(.1);assert(first.Density==0 and lighting.FogEnd==100000)
 card.Options['Light level']:Set(90);card.loop(.1);assert(lighting.Ambient.r==90)
 card.Options['Time Changer']:Set(true);card.Options['Fast time']:Set(true);card.Options['Day length']:Set(48)
 card.loop(0);local before=lighting.ClockTime;card.loop(12);near((lighting.ClockTime-before)%24,6,'a quarter of a 48 second day')
 card:Toggle(false)
 assert(lighting.Ambient=='a' and lighting.OutdoorAmbient=='b' and lighting.FogEnd==500 and lighting.ClockTime==7)
 near(first.Density,.7);assert(first.Haze==2 and lighting.ChildAdded:Count()==0)
 M.destroy()
end

---------------------------------------------------------------- CameraZoom
do
 local player={CameraMinZoomDistance=.5,CameraMaxZoomDistance=128,CameraMode='LockFirstPerson'}
 host.LocalPlayer=player
 local M='''+module('Render/CameraZoom.lua')+r'''
 M.init({host=host,services={cameraAccess={ThroughWalls=function() return true end}}})
 local f=features.CameraZoom;f:set(true)
 assert(player.CameraMaxZoomDistance==400 and player.CameraMode=='Classic')
 local writes=f.writes;for _=1,60 do frame(1/60) end;assert(f.writes==writes,'an unchanged status is not redrawn every frame')
 player.CameraMaxZoomDistance=30;frame(1/60);assert(player.CameraMaxZoomDistance==400,'the unlock is kept')
 f:set(false)
 assert(player.CameraMaxZoomDistance==30 and player.CameraMode=='LockFirstPerson' and player.CameraMinZoomDistance==.5,
  'the limits the game set last come back')
 M.destroy()
end

---------------------------------------------------------------- AnimationPlayer
do
 local tracks={}
 local function character()
  local animator={LoadAnimation=function(_,anim)
   local t={Stopped=signal(),id=anim.AnimationId,plays=0}
   function t:Play() self.plays+=1 end
   function t:Stop() self.stopped=true end
   function t:Destroy() self.destroyed=true end
   function t:AdjustSpeed(v) self.speed=v end
   table.insert(tracks,t);return t
  end}
  local humanoid={FindFirstChildOfClass=function() return animator end}
  return {FindFirstChildOfClass=function() return humanoid end,WaitForChild=function() return humanoid end}
 end
 local Instance={new=function() return {Destroy=function() end} end}
 host.LocalPlayer={Character=character(),CharacterAdded=signal()};host.Players={LocalPlayer=host.LocalPlayer}
 host.configData={values={['Universal.Animations.Saved']={'111','222'}}}
 local M='''+module('Other/AnimationPlayer.lua')+r'''
 local card=M.init({host=host,framework=framework})
 -- Picking a saved ID used to do nothing.
 card.Options['Saved Animations']:Set('222',true);flush()
 local t=tracks[#tracks];assert(card.Enabled and t.id=='rbxassetid://222' and t.plays==1,'a saved ID plays')
 assert(next(card.Options['Saved Animations'].selected)==nil,'the row is free to be picked again')
 for i=2,4 do t.Stopped:Fire();assert(t.plays==i,'it restarts every time something stops it') end
 card.Options.Speed:Set(2.5);assert(t.speed==2.5,'speed changes at once')
 -- Respawn worked only until the card was switched off for the first time.
 card:Toggle(false);assert(t.stopped);card:Toggle(true)
 local count=#tracks;host.LocalPlayer.Character=character();host.LocalPlayer.CharacterAdded:Fire(host.LocalPlayer.Character)
 assert(#tracks==count+1 and tracks[#tracks].speed==2.5,'a respawn resumes at the chosen speed')
 card.Options['Animation ID'].Value='333';card.Options['Save Animation'].definition.Function()
 assert(host.configData.values['Universal.Animations.Saved'][1]=='333','save takes the typed ID, not the playing one')
 card:Toggle(false);assert(host.LocalPlayer.CharacterAdded:Count()==0);M.destroy()
end

---------------------------------------------------------------- RejoinServer
do
 local calls,refuse={},false
 local service={TeleportInitFailed=signal()}
 function service:TeleportToPlaceInstance(place,job) table.insert(calls,'instance '..job);if refuse then error('refused') end end
 function service:Teleport(place) table.insert(calls,'any '..place) end
 local game={PlaceId=5,JobId='job',GetService=function() return service end}
 local me={};host.LocalPlayer=me
 local action
 local registries={wurstOptions=function() return {RegisterAction=function(_,_,fn) action=fn;return {Unregister=function() end} end} end,moduleSearch=function() end}
 local M='''+module('Other/RejoinServer.lua')+r'''
 M.init({host=host,services={registries=registries}})
 action();assert(table.concat(calls,',')=='instance job')
 service.TeleportInitFailed:Fire({});assert(#calls==1,"another player's failure is ignored")
 service.TeleportInitFailed:Fire(me);assert(calls[2]=='any 5','a full server falls back to another one')
 assert(service.TeleportInitFailed:Count()==0,'one fallback per press')
 refuse=true;action();assert(calls[4]=='any 5' and service.TeleportInitFailed:Count()==0)
 refuse=false;action();M.destroy();assert(service.TeleportInitFailed:Count()==0)
end
print('PASS comfort modules: FieldOfView, Fullbright, CameraZoom, AnimationPlayer, RejoinServer')
'''

presets = audit_menu.build(debug=True).read_text(encoding='utf-8') + r'''
local optimizer
for _,f in ipairs(ex.allFeatures) do if f.name=='Optimizer' then optimizer=f end end
assert(optimizer and optimizer.configKey=='Universal.ImproveFPS')
local states=ex.configData.states
-- A RUN button animates until its action ends, so waiting has to really pause.
task.spawn=function(fn,...) assert(coroutine.resume(coroutine.create(fn),...)) end
task.wait=function() if coroutine.isyieldable() then coroutine.yield() end;return 0 end
states['Universal.ImproveFPS.Hidedistantscenery']=nil
local function press(label)
 local row=assert(optimizer.options:FindFirstChild('Option_'..(label:gsub('%W',''))),'preset row missing: '..label)
 for _,node in ipairs(row:GetDescendants()) do
  if node:IsA('TextButton') and node.Text=='RUN' then node.MouseButton1Click:Fire();return end
 end
 error('no RUN button: '..label)
end
press('Preset: maximum FPS')
assert(optimizer.enabled,'a preset turns Optimizer on')
-- An option still at its default has no saved value, so only changed ones are listed.
for _,key in ipairs({'Simplematerials','Lowdetailmeshes','Simplifyterrain'}) do
 assert(states['Universal.ImproveFPS.'..key]==true,'maximum selects and saves '..key)
end
for _,key in ipairs({'HidegameUI','HideworldUI','HideRobloxpanels','Hidedistantscenery','Disablelocallights'}) do
 assert(states['Universal.ImproveFPS.'..key]~=true,'maximum must not hide game information: '..key)
end
press('Preset: light')
assert(states['Universal.ImproveFPS.Removetextures']==false and states['Universal.ImproveFPS.Simplematerials']==false
 and states['Universal.ImproveFPS.Simplelighting']==true and states['Universal.ImproveFPS.Disableparticles']~=false)
print('PASS Optimizer presets: real switches, saved options, nothing hidden')
'''


def run(source: str, name: str) -> None:
    with tempfile.TemporaryDirectory(prefix='comfort-') as tmp:
        path = Path(tmp) / f'{name}.luau'
        path.write_text(source, encoding='utf-8')
        done = subprocess.run([os.environ.get('LUAU', 'luau'), str(path)], capture_output=True, text=True, timeout=60)
        if done.returncode:
            raise SystemExit(f'{name}:\n{done.stdout[-1500:]}\n{done.stderr}')
        print(done.stdout.strip().splitlines()[-1])


if __name__ == '__main__':
    run(script, 'modules')
    run(presets, 'presets')
