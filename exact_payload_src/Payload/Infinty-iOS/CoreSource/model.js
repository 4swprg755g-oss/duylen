import * as T from 'three'
import {invisible,offsets} from './asset.js'
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js'

const group=(p,n,x=0,y=0,z=0)=>{const g=new T.Group();g.name=n;p.add(g);g.position.set(x,y,z);return g}
function surface(rows,N=32,power=.82){
 // Rounded polygon cross sections, from the bottom to the top.
 const points=[],idx=[]
 for(let j=0;j<rows.length;j++){
  const [y,w,d,z=0,x=0,bend=0]=rows[j]
  for(let k=0;k<N;k++){
   const a=k/N*Math.PI*2,s=Math.sin(a),c=Math.cos(a),sp=v=>Math.sign(v)*Math.pow(Math.abs(v),power)
   points.push(x+w*sp(s),y+bend*Math.abs(s),z+d*sp(c))
   const i=j*N+k,r=j*N+(k+1)%N
   if(j)idx.push(i-N,r-N,i,i,r-N,r)
  }
 }
 const top=(rows.length-1)*N
 for(let k=1;k<N-1;k++)idx.push(0,k+1,k,top,top+k,top+k+1)
 const g=new T.BufferGeometry()
 g.setAttribute('position',new T.Float32BufferAttribute(points,3));g.setIndex(idx);g.computeVertexNormals()
 return g
}
function add(p,geo,m,x=0,y=0,z=0){
 const o=new T.Mesh(geo,m);o.position.set(x,y,z);p.add(o)
 return o
}
const shell=(p,m,r,n,k)=>add(p,surface(r,n,k),m)
const sphere=new T.SphereGeometry(1,28,18)
function oval(p,m,x,y,z,w,h,d){
 const o=add(p,sphere,m,x,y,z);o.scale.set(w,h,d);return o
}
function block(p,m,x,y,z,w,h,d,r=.015){
 return add(p,new RoundedBoxGeometry(w,h,d,2,r),m,x,y,z)
}
function disc(p,m,x,y,z,r,d,side=false){
 const o=add(p,new T.CylinderGeometry(r,r,d,32),m,x,y,z)
 if(side)o.rotation.z=Math.PI/2
 else o.rotation.x=Math.PI/2
 return o
}
export function makeModel(female=false){
 const root=new T.Group();root.name=female?'Forma_F':'Forma_M'
 const finish=(name,color,metalness=.25,roughness=.34)=>Object.assign(new T.MeshStandardMaterial({color,metalness,roughness}),{name})
 const ivory=finish('Pearl',0xd5e0f2,.28,.335),slate=finish('Carbon',0x232d3b,.38,.39),
 dark=finish('Rubber',0x111620,.12,.57),alloy=finish('Titanium',0x647789,.65,.28),
 glass=finish('Visor',0x111c2b,.62,.18),teal=finish('Jade',0x30cfb7,.31,.32),
 lamp=finish('Signal',0x7cffe3,.05,.26)
 lamp.emissive.setHex(0x27faca);lamp.emissiveIntensity=1.05
 const light=finish('Pearl light',0xe3eaf5,.19,.35)
 const legs={},arms={},signals={},traces={},bridges={},caps={}
 const accents=[]
 function coat(mesh,part,side){mesh.userData={part,side};accents.push(mesh);return mesh}
 let chestW=female?.814:1,hipW=female?1.11:1
 const base=group(root,'Figure'),pelvis=group(base,'Hips')
 const trunk=group(pelvis,'Spine')
 const neck=group(trunk,'Neck',0,2.41,0)
 const head=group(neck,'Head',0,.378,0)
 function tag(obj,part,side=''){obj.userData={part,side};return obj}
 tag(trunk,'torso');tag(pelvis,'torso');tag(neck,'head');tag(head,'head')
 // Helmet, wraparound lens, cheek locks, vents
 const helmet=group(head,'Helmet')
 helmet.scale.setScalar(female?.93:1)
 oval(helmet,dark,0,.49,-.022,.441,.555,.43)
 coat(shell(helmet,ivory,[[.35,.41,.4,-.055],[.65,.467,.46,-.028],[.78,.445,.448,-.042],[.91,.383,.386,-.06],[1.01,.27,.28,-.072],[1.054,.139,.169,-.07],[1.067,.035,.05,-.075]]),'head')
 shell(helmet,glass,[[.275,.232,.265,.12],[.352,.332,.37,.094],[.53,.439,.442,.047],[.645,.438,.457,.027],[.728,.42,.411,.018]],40,.75)
 shell(helmet,light,[[.664,.465,.488,-.004,0,-.045],[.693,.47,.492,-.005,0,-.04],[.754,.452,.46,-.016],[.816,.427,.442,-.032]],40,.79)
 shell(helmet,ivory,[[.037,.121,.169,.153],[.094,.213,.289,.118],[.25,.303,.336,.084,0,.093],[.297,.314,.33,.088,0,.09]],26,.8)
 block(helmet,slate,0,.157,.404,.218,.08,.05,.019)
 block(helmet,lamp,0,.158,.433,.109,.014,.007,.003)
 for(const s of [-1,1]){
  const jaw=block(helmet,ivory,.324*s,.32,.148,.125,.405,.358,.055)
  jaw.rotation.z=-s*.49;jaw.rotation.x=-.48
  disc(helmet,slate,s*.44,.493,-.06,.191,.082,true)
  disc(helmet,alloy,s*.49,.493,-.06,.14,.024,true)
  disc(helmet,teal,s*.509,.493,-.06,.113,.025,true)
  disc(helmet,dark,s*.524,.493,-.06,.079,.017,true)
  block(helmet,lamp,.17*s,.512,.471,.257,.044,.042,.02).rotation.set(0,s*.30,s*.09,'YXZ')
  block(helmet,lamp,.049*s,.507,.488,.1,.039,.028,.012)
  block(helmet,alloy,.164*s,.907,.29,.027,.21,.026,.007).rotation.set(-.72,-s*.27,0)
 }
 // Flexible collar, stacked plates, back spine
 oval(neck,slate,0,.24,0,.233,.394,.22)
 for(let i=0;i<4;i++)shell(neck,i===2?teal:dark,[[.09+.07*i,.246,.245],[.13+.07*i,.245,.245]])
 const core=group(trunk,'Armor');core.scale.set(chestW,1,female?.9:1)
 shell(core,dark,[[.14,.54,.311],[.61,.505,.33],[1.33,.704,.384],[2.08,.91,.41],[2.34,.318,.273]])
 for(let i=0;i<3;i++){
  const y=.39+i*.307,r=(female?.443:.501)+.064*i
  shell(core,i===2?alloy:slate,[[y,r*.78,.344,0,0,.087],[y+.053,r,.38,0,0,.098],[y+.295,r+.05,.387,0,0,.14],[y+.325,r,.36,0,0,.125]],20,.73)
  block(core,alloy,0,y+.21,-.38,.33,.243,.104,.036)
  for(const s of [-1,1]){
   const a=block(core,alloy,s*r*.94,y+.235,-.01,.15,.242,.512,.044);a.rotation.z=.35*s
  }
 }
 shell(core,slate,[[1.069,.571,.36],[1.35,.777,.47],[1.89,.92,.46],[2.15,.938,.41],[2.392,.391,.308]])
 coat(shell(core,ivory,[[1.177,.581,.409,0,0,.22],[1.225,.664,.448,0,0,.21],[1.404,.819,.485,.01,0,.134],[1.814,.969,.523,.02],[2.06,.948,.472],[2.188,.83,.419],[2.33,.51,.336],[2.355,.358,.303]],32,.82),'torso')
 // Inlaid clavicle chevrons
 for(const s of [-1,1]){
  for(const back of [1,-1]){
   const plate=block(core,light,.456*s,1.885,.467*back,.85,.435,.172,.071)
   plate.rotation.set(0,.34*s*back,.18*s,'YXZ')
   const rim=block(core,slate,.447*s,1.597,.43*back,.8,.047,.136,.015)
   rim.rotation.set(0,.34*s*back,.264*s,'YXZ')
   const accent=block(core,teal,.637*s,1.701,.477*back,.26,.047,.043)
   accent.rotation.set(0,.38*s*back,.25*s,'YXZ')
  }
  const clav=block(core,alloy,.44*s,2.241,.107,.64,.108,.48,.044)
  clav.rotation.z=-.19*s
 }
 shell(core,slate,[[2.258,.474,.376],[2.36,.438,.37],[2.404,.357,.33]])
 shell(core,alloy,[[2.387,.37,.334],[2.418,.365,.331]])
 for(const s of [1,-1]){
  disc(core,dark,0,1.812,.616*s,.214,.076)
  disc(core,alloy,0,1.812,.656*s,.165,.021)
  disc(core,teal,0,1.812,.669*s,.128,.016)
  disc(core,lamp,0,1.812,.682*s,.088,.01)
 }
 const hip=group(pelvis,'Hip guard');hip.scale.x=hipW
 shell(hip,slate,[[-.327,.261,.295],[-.15,.611,.386],[.18,.695,.4],[.382,.565,.345]])
 shell(hip,alloy,[[.206,.677,.41],[.36,.595,.385]])
 shell(hip,ivory,[[-.33,.142,.297,.018],[-.284,.229,.348,.02],[.059,.44,.426,.042],[.18,.485,.411,.022]],20,.73)
 block(hip,dark,0,.272,.4,.374,.179,.05,.036)
 block(hip,teal,0,.272,.428,.214,.037,.015)
 for(const s of [-1,1]){
  const side=s>0?'L':'R'
  const bridge=tag(group(trunk,side+' clavicle',s*.63*chestW,1.967,0),'shoulder',side)
  block(bridge,slate,s*.198,0,0,.6,.324,.416,.09)
  block(bridge,alloy,s*.198,.162,0,.59,.079,.349,.031)
  bridges[side]=bridge
  const arm=tag(group(trunk,side+' arm',s*1.125,1.96,0),'arm',side)
  arm.rotation.z=s*.366
  const fore=group(arm,side+' elbow',0,-1.311,0)
  fore.rotation.x=-.155
  const hand=group(fore,side+' palm',0,-1.167,0)
  arms[side]={arm,fore,hand}
  oval(arm,dark,-s*.052,-.077,0,.394,.43,.413)
  // overlapping shoulder cap and bicep shell
  const pivot=tag(group(trunk,side+' shoulder joint'),'shoulder',side)
  const cap=caps[side]=tag(group(pivot,side+' pauldron',s*.07,0,0),'shoulder',side)
  cap.rotation.z=-s*.183
  coat(shell(cap,ivory,[[-.263,.395,.447,0,s*.045],[-.203,.437,.481,0,s*.038],[.069,.432,.462],[.258,.35,.391,0,-s*.037],[.377,.203,.267,0,-s*.085],[.399,.098,.117,0,-s*.107]],28,.85),'shoulder',side)
  shell(cap,alloy,[[-.302,.379,.421,0,s*.056],[-.251,.408,.456,0,s*.045]])
  for(let k=0;k<2;k++)block(cap,slate,s*(.127+.068*k),-.081,.463-.014*k,.031,.124,.026,.009).rotation.set(0,s*.33,-s*.33)
  disc(cap,dark,s*.416,-.003,0,.179,.097,true)
  disc(cap,alloy,s*.471,-.003,0,.121,.028,true)
  disc(cap,lamp,s*.491,-.003,0,.061,.019,true)
  oval(arm,slate,0,-.797,0,.291,.688,.301)
  shell(arm,alloy,[[-1.165,.227,.225],[-.776,.311,.33],[-.374,.302,.298]])
  coat(shell(arm,ivory,[[-1.103,.205,.246,.005],[-1.044,.26,.283],[-.758,.321,.346],[-.561,.33,.343],[-.48,.301,.311]],26),'arm',side)
  shell(arm,slate,[[-.492,.312,.318],[-.451,.312,.319]])
  block(arm,dark,s*.279,-.806,0,.061,.43,.127,.024)
  oval(fore,dark,0,0,0,.244,.264,.25)
  disc(fore,alloy,s*.198,0,0,.187,.088,true)
  disc(fore,slate,s*.249,0,0,.144,.041,true)
  oval(fore,slate,0,-.579,0,.241,.654,.235)
  coat(shell(fore,light,[[-1.037,.18,.194],[-.963,.217,.222],[-.595,.271,.285],[-.334,.298,.301],[-.171,.246,.261]],24,.72),'arm',side)
  const guard=block(fore,slate,s*.237,-.517,.032,.09,.646,.26,.038)
  guard.rotation.z=-s*.129
  block(fore,lamp,s*.296,-.438,.038,.027,.27,.044,.012).rotation.z=-s*.129
  shell(fore,slate,[[-1.132,.173,.184],[-1.034,.193,.206]])
  shell(fore,teal,[[-1.064,.197,.21],[-1.031,.198,.21]])
  oval(hand,dark,0,-.062,0,.166,.214,.183)
  const palm=group(hand,side+' glove',0,-.079,0);palm.rotation.y=s*.74
  block(palm,slate,0,-.144,0,.337,.36,.213,.072)
  coat(block(palm,light,s*.009,-.136,.101,.31,.251,.092,.043),'arm',side)
  for(let i=0;i<4;i++){
   const f=group(palm,side+' digit '+i,s*(i-1.5)*.084,-.294,0)
   f.rotation.set(.21,0,s*(i-1.5)*.071)
   const len=[.261,.295,.276,.202][i]
   block(f,dark,0,-len*.37,0,.076,len*.78,.083,.031)
   block(f,alloy,0,-.079,.046,.064,.11,.024,.012)
   block(f,slate,0,-len*.885,-.026,.069,len*.53,.077,.028).rotation.x=.47
   if(i===(female?0:1))signals[side]=group(f,'Emitter',0,-len,-.027)
  }
  block(palm,dark,-s*.196,-.215,-.037,.107,.293,.12,.05).rotation.z=-s*.49
  const thigh=tag(group(pelvis,side+' thigh',s*.399*hipW,-.075,0),'leg',side)
  thigh.rotation.z=s*.093
  const shin=group(thigh,side+' shin',0,-1.811,0);shin.rotation.z=-s*.03
  const foot=group(shin,side+' foot',0,-1.827,0)
  foot.rotation.z=-s*.063;foot.rotation.y=s*.14
  legs[side]={thigh,shin,foot}
  oval(thigh,dark,0,0,0,.338,.392,.362)
  oval(thigh,slate,0,-.856,0,.388,.873,.373)
  coat(shell(thigh,ivory,[[-1.524,.249,.253],[-1.441,.314,.322],[-.86,.409,.402],[-.417,.434,.434],[-.225,.405,.401],[-.122,.334,.344]],28,.82),'leg',side)
  block(thigh,alloy,s*.366,-.885,0,.076,1.045,.263,.036).rotation.z=-s*.115
  block(thigh,dark,s*.408,-.729,.013,.047,.627,.113,.022).rotation.z=-s*.12
  block(thigh,teal,s*.428,-.681,.037,.034,.329,.044,.016).rotation.z=-s*.12
  const panel=block(thigh,alloy,s*.219,-.961,.344,.052,.729,.037,.015)
  panel.rotation.set(.111,s*.408,-s*.099,'YXZ')
  for(let k=0;k<3;k++){
   const vent=block(thigh,slate,s*(.218+.004*k),-.554+.064*k,.389,.155,.022,.027,.007)
   vent.rotation.set(0,s*.338,s*.156,'YXZ')
  }
  shell(thigh,alloy,[[-1.584,.247,.27],[-1.494,.291,.301]])
  oval(shin,dark,0,0,0,.293,.395,.301)
  disc(shin,alloy,.253*s,-.022,0,.2,.131,true)
  disc(shin,dark,.323*s,-.022,0,.13,.032,true)
  block(shin,slate,0,-.047,.22,.463,.536,.25,.095).rotation.x=-.066
  block(shin,alloy,0,-.021,.345,.316,.369,.055,.047)
  block(shin,lamp,0,.04,.384,.16,.029,.011)
  oval(shin,slate,0,-.99,-.047,.282,.897,.295)
  coat(shell(shin,light,[[-1.647,.211,.208],[-1.585,.249,.244],[-.83,.314,.351,-.019],[-.451,.336,.368,-.032],[-.274,.304,.306,-.028],[-.206,.261,.274,-.022]],24,.8),'leg',side)
  block(shin,slate,s*.275,-.827,-.055,.08,.907,.175,.039).rotation.z=-s*.078
  block(shin,alloy,0,-.927,.313,.054,.984,.032,.014).rotation.x=.116
  shell(shin,slate,[[-1.776,.217,.213],[-1.634,.227,.224]])
  shell(shin,teal,[[-1.708,.225,.223],[-1.667,.227,.225]])
  oval(foot,dark,0,0,0,.236,.265,.236)
  shell(foot,dark,[[-.388,.265,.459,.176],[-.333,.297,.518,.17],[-.236,.294,.501,.171]],24,.56)
  shell(foot,alloy,[[-.259,.298,.511,.17],[-.203,.293,.494,.17]],24,.56)
  shell(foot,ivory,[[-.218,.282,.49,.167],[-.134,.281,.462,.163],[-.08,.257,.328,.048],[.078,.217,.234,-.028]],24,.64)
  block(foot,slate,0,-.061,.258,.412,.079,.343,.037).rotation.x=.327
  block(foot,teal,0,-.14,.59,.184,.031,.025)
  const line=tag(group(root,side+' signal'),'arm',side)
  add(line,new T.CylinderGeometry(.012,.024,1,10),lamp,0,.5)
  traces[side]=line
 }
 // Display prop. Data written to a Unity file is limited to its existing mount scales.
 function makeProp(label){
  const obj=tag(group(root,'Prop '+label),'gun',label)
  const body=group(obj,'Housing',0,.34,.01)
  const slab=(m,x,y,z,w,h,d,r=.024)=>block(body,m,x,y,z,w,h,d,r)
  const tube=(m,x,y,r,len)=>disc(body,m,x,y,0,r,len,true)
  slab(slate,-.025,0,0,1.29,.371,.283,.062)
  slab(alloy,.134,.209,0,1.44,.08,.187,.012)
  slab(dark,.459,.151,0,.997,.111,.21)
  slab(ivory,-.757,.012,0,.61,.224,.204,.065)
  slab(slate,-1.002,-.101,0,.259,.439,.256,.049).rotation.z=.15
  slab(dark,-1.127,-.09,0,.069,.494,.264).rotation.z=.15
  slab(dark,-.02,-.337,0,.189,.451,.164,.045).rotation.z=-.221
  slab(teal,-.078,-.548,0,.215,.058,.182)
  slab(alloy,.405,-.302,0,.238,.333,.198,.044).rotation.z=.176
  slab(slate,.434,-.445,0,.259,.133,.224)
  slab(teal,.437,-.493,0,.261,.029,.228)
  tube(dark,1.057,.014,.128,1.121)
  slab(ivory,.943,.015,0,.882,.272,.26,.051)
  tube(alloy,1.475,.014,.097,.443)
  tube(teal,1.548,.014,.141,.099)
  tube(slate,1.728,.014,.164,.309)
  tube(alloy,1.885,.014,.153,.046)
  tube(dark,1.913,.014,.112,.023)
  tube(lamp,1.932,.014,.072,.018)
  slab(slate,-.13,.281,0,.412,.149,.149)
  tube(slate,-.124,.405,.124,.569)
  for(const s of [-1,1]){
   tube(alloy,-.126+s*.243,.405,.143,.128)
   tube(glass,-.126+s*.312,.405,.109,.021)
   slab(teal,-.014,.011,s*.144,1.041,.251,.042,.031)
   slab(dark,-.111,.008,s*.172,.649,.141,.029)
   slab(lamp,-.122,.009,s*.195,.443,.041,.026,.009)
   slab(slate,-.742,.016,s*.105,.281,.059,.019)
   for(let i=0;i<5;i++)slab(slate,.706+i*.116,.022,s*.132,.051,.165,.015,.006).rotation.z=-.235
  }
  return obj
 }
 const props={}
 const columns={}
 function beam(part,side,power,anchor,point,angle){
  const key=part+side
  if(!(power>1)){if(columns[key])columns[key].visible=false;return}
  if(!columns[key]){
   const beam=columns[key]=tag(group(root,'Column '+key),part,side)
   const radius=part==='head'?.052:.035
   add(beam,new T.CylinderGeometry(radius*.55,radius,1,12),teal,0,.5)
   add(beam,new T.CylinderGeometry(radius*.22,radius*.32,1,10),lamp,0,.5,radius*.86)
   oval(beam,lamp,0,1,0,radius*.75,.005,radius*.75)
  }
  const beam=columns[key];beam.visible=true
  beam.position.copy(anchor.localToWorld(new T.Vector3(...point)))
  beam.scale.set(base.scale.x,base.scale.y*2.8*Math.log10(power),base.scale.z)
  beam.rotation.z=angle
 }
 function mount(get,shown){
  for(const site of ['R','L','BR','BL']){
   const visible=shown.includes(site)&&(site.length>1||arms[site].arm.visible)
   if(!visible){if(props[site])props[site].visible=false;continue}
   const obj=props[site]??=makeProp(site)
   obj.visible=true
   const sign=site.endsWith('L')?1:-1
   const x=get('gunX',site),y=get('gunY',site),z=get('gunZ',site)
   obj.scale.set(x,y,z).multiplyScalar(base.scale.y)
   if(site.length===1){
    arms[site].hand.localToWorld(obj.position.set(0,-.309,.118))
    obj.rotation.set(.06,sign===1?-.205:Math.PI+.205,-.87,'YXZ')
   }else{
    trunk.localToWorld(obj.position.set(sign*.545,1.415,-.755))
    obj.rotation.set(0,sign===1?0:Math.PI,1.175,'YXZ')
   }
  }
 }
 function pose(get,part,sel,shown=[]){
  const val=(k,s='')=>T.MathUtils.clamp(get(k,s),.1,10)
  base.scale.setScalar(val('size'))
  pelvis.scale.set(val('breadth'),val('stature'),val('bodyDepth'))
  trunk.scale.set(val('chest'),val('height'),val('thick'))
  neck.scale.set(val('neckW'),val('neck'),val('neckW'))
  head.scale.set(val('wide'),val('head'),val('depth'))
  const {drop,front,shift}=offsets(female?'F':'M',get)
  const attached=get('headMode')===3,parent=attached?trunk:neck
  if(head.parent!==parent)parent.add(head)
  head.position.set(shift*.08,(attached?2.41:0)+.378-drop*.08,front*.08)
  head.visible=!invisible('head',get)
  for(const child of neck.children)if(child!==head)child.visible=head.visible&&!attached&&drop<5
  for(const s of ['L','R']){
   const {arm,fore,hand}=arms[s],{thigh,shin,foot}=legs[s],dir=s==='L'?1:-1
   arm.visible=!invisible('arm',get,s);thigh.visible=!invisible('leg',get,s)
   bridges[s].visible=arm.visible||get('shoulderPole',s)>1
   arm.position.x=dir*chestW*(.718+.407*val('shoulder',s))
   bridges[s].scale.set(chestW*val('shoulder',s),val('shoulderW',s),val('shoulderW',s))
   caps[s].scale.set(1,val('shoulderW',s),val('shoulderW',s))
   const w=val('width',s)*(female?.837:1),l=val('legW',s)*(female?.95:1)
   arm.scale.set(w,val('arm',s)*(female?.96:1),w)
   const pivot=caps[s].parent
   pivot.visible=bridges[s].visible
   pivot.position.copy(arm.position)
   pivot.quaternion.copy(arm.quaternion)
   if(arm.visible)pivot.scale.copy(arm.scale)
   else pivot.scale.setScalar(female?.87:1)
   fore.scale.y=val('fore',s)
   hand.scale.setScalar(val('palm',s))
   thigh.scale.set(l,val('leg',s)*(female?1.055:1),l)
   shin.scale.y=val('calf',s);foot.scale.setScalar(val('foot',s))
  }
  for(const item of accents){
   const {part:p,side:s}=item.userData
   item.material=(p===part||p==='shoulder'&&part==='arm')&&(!s||sel==='B'||s===sel)?teal:ivory
  }
  pelvis.position.y=0;pelvis.updateWorldMatrix(true,true)
  const feet=['L','R'].filter(s=>legs[s].thigh.visible)
  const bottom=feet.length?Math.min(...feet.map(s=>legs[s].foot.localToWorld(new T.Vector3(0,-.388,.17)).y)):-4.08*base.scale.y*pelvis.scale.y
  pelvis.position.y=-bottom/base.scale.y
  root.updateMatrixWorld(true)
  for(const s of ['L','R']){
   const t=traces[s],v=get('pole',s)
   const dir=s==='L'?1:-1
   beam('leg',s,legs[s].thigh.visible?get('legPole',s):1,legs[s].foot,[0,-.16,.56],-dir*.53)
   beam('shoulder',s,get('shoulderPole',s),caps[s],[0,.28,0],-dir*.15)
   t.visible=arms[s].arm.visible&&v>1.00001
   if(!t.visible)continue
   signals[s].getWorldPosition(t.position)
   t.scale.y=base.scale.y*2.8*Math.log10(v)
   t.rotation.z=s==='L'?-.288:.288
  }
  beam('head','',head.visible?get('headPole'):1,helmet,[0,1.04,0],0)
  mount(get,shown)
  root.updateMatrixWorld(true)
 }
 return {root,pose,teal,base,legs,head,helmet,trunk}
}
