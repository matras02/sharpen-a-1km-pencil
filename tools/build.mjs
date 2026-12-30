import fs from 'node:fs'
import {fileURLToPath} from 'node:url'
process.chdir(fileURLToPath(new URL('../',import.meta.url)))
let id=0
function item(type,name,kids='',props=''){
  return '<Item class="'+type+'" referent="RBX'+(++id)+'"><Properties><string name="Name">'+name+'</string>'+props+'</Properties>'+kids+'</Item>\n'
}
function scripts(where){
  return fs.readdirSync('src/'+where).filter(n=>n.endsWith('.luau')).map(n=>{
    let type = n.endsWith('.server.luau')?'Script':n.endsWith('.client.luau')?'LocalScript':'ModuleScript'
    const code=fs.readFileSync('src/'+where+'/'+n,'utf8').replace(/^\uFEFF/,'').replaceAll(']]>',']]]]><![CDATA[>')
    return item(type,n.split('.')[0],'','<ProtectedString name="Source"><![CDATA['+code+']]></ProtectedString>')
  }).join('')
}
let world='' // Desk is constructed by Workshop on Play, or baked with StudioView.
let xml='<roblox version="4"><External>null</External><External>nil</External>\n'
xml+=item('Workspace','Workspace',world,'<bool name="StreamingEnabled">false</bool><float name="FallenPartsDestroyHeight">-45</float>')
xml+=item('Lighting','Lighting','','<float name="Brightness">2.25</float><bool name="GlobalShadows">true</bool><string name="TimeOfDay">14:20:00</string>')
xml+=item('ReplicatedStorage','ReplicatedStorage',item('Folder','Pencil',scripts('shared')+item('RemoteEvent','Action')+item('RemoteEvent','Reply')))
xml+=item('ServerScriptService','ServerScriptService',item('Folder','Game',scripts('server')))
xml+=item('StarterPlayer','StarterPlayer',item('StarterPlayerScripts','StarterPlayerScripts',item('Folder','PencilClient',scripts('client'))),'<token name="CameraMode">1</token><float name="CharacterWalkSpeed">15</float>')
xml+='</roblox>\n'
const dest=process.argv[2]||'Rebuilt.rbxlx'
fs.writeFileSync(dest,xml)
console.log(dest,fs.statSync(dest).size,'bytes')
