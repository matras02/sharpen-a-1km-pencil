const palette={"ink":"172C3C","slate":"2B4655","edge":"476371","paper":"FFF7E4","white":"FFFEF6","dim":"C5D6D6","amber":"FFCE52","brass":"C78028","jade":"147C69","mint":"74E4B4","red":"B8402A","coral":"FF9371","wood":"E6A36B","graphite":"556271","gold":"FFB52A","line":"EAE2CE","gray":"50646A"}, icons={"coin":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"1\" y=\"2\" width=\"22\" height=\"22\" rx=\"11\" fill=\"#C78028\"/><rect x=\"1\" y=\"0\" width=\"22\" height=\"22\" rx=\"11\" fill=\"#FFCE52\"/><rect x=\"4\" y=\"3\" width=\"16\" height=\"16\" rx=\"8\" fill=\"#C78028\"/><rect x=\"5\" y=\"4\" width=\"14\" height=\"14\" rx=\"7\" fill=\"#FFCE52\"/><rect x=\"10\" y=\"6\" width=\"4\" height=\"10\" rx=\"2\" fill=\"#FFFEF6\"/><rect x=\"6\" y=\"2\" width=\"5\" height=\"2\" rx=\"1\" fill=\"#FFFEF6\"/></svg>","bag":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"7\" y=\"1\" width=\"10\" height=\"8\" rx=\"4\" fill=\"#E6A36B\"/><rect x=\"9\" y=\"3\" width=\"6\" height=\"6\" rx=\"2\" fill=\"#172C3C\"/><rect x=\"1\" y=\"11\" width=\"22\" height=\"10\" rx=\"3\" fill=\"#C78028\"/><rect x=\"3\" y=\"5\" width=\"18\" height=\"18\" rx=\"5\" fill=\"#E6A36B\"/><rect x=\"3\" y=\"5\" width=\"18\" height=\"8\" rx=\"4\" fill=\"#FFCE52\"/><rect x=\"6\" y=\"14\" width=\"12\" height=\"7\" rx=\"2\" fill=\"#C78028\"/><rect x=\"10\" y=\"11\" width=\"4\" height=\"5\" rx=\"1\" fill=\"#FFF7E4\"/></svg>","plane":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"3\" y=\"6\" width=\"5\" height=\"12\" rx=\"2\" fill=\"#E6A36B\"/><rect x=\"2\" y=\"4\" width=\"7\" height=\"4\" rx=\"2\" fill=\"#E6A36B\"/><rect x=\"10\" y=\"5\" width=\"4\" height=\"12\" rx=\"1\" fill=\"#C5D6D6\" transform=\"rotate(23 12 11)\"/><rect x=\"17\" y=\"9\" width=\"4\" height=\"7\" rx=\"2\" fill=\"#E6A36B\"/><rect x=\"16\" y=\"7\" width=\"6\" height=\"5\" rx=\"2\" fill=\"#E6A36B\"/><rect x=\"1\" y=\"13\" width=\"22\" height=\"6\" rx=\"2\" fill=\"#FFCE52\"/><rect x=\"1\" y=\"17\" width=\"22\" height=\"3\" rx=\"1\" fill=\"#C78028\"/><rect x=\"1\" y=\"20\" width=\"22\" height=\"2\" rx=\"1\" fill=\"#FFFEF6\"/><rect x=\"6\" y=\"15\" width=\"3\" height=\"2\" rx=\"1\" fill=\"#172C3C\"/></svg>","blade":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"5\" y=\"2\" width=\"14\" height=\"20\" rx=\"2\" fill=\"#2B4655\"/><rect x=\"5\" y=\"2\" width=\"14\" height=\"14\" rx=\"2\" fill=\"#476371\"/><rect x=\"10\" y=\"5\" width=\"4\" height=\"8\" rx=\"2\" fill=\"#FFF7E4\"/><rect x=\"5\" y=\"19\" width=\"14\" height=\"3\" rx=\"1\" fill=\"#FFCE52\"/></svg>","width":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"1\" y=\"3\" width=\"4\" height=\"18\" rx=\"1\" fill=\"#147C69\"/><rect x=\"19\" y=\"3\" width=\"4\" height=\"18\" rx=\"1\" fill=\"#147C69\"/><rect x=\"7\" y=\"7\" width=\"10\" height=\"10\" rx=\"2\" fill=\"#2B4655\"/><rect x=\"7\" y=\"13\" width=\"10\" height=\"4\" rx=\"1\" fill=\"#FFCE52\"/></svg>","speed":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"5\" y=\"2\" width=\"4\" height=\"20\" rx=\"2\" fill=\"#2B4655\" transform=\"rotate(23 7 12)\"/><rect x=\"11\" y=\"2\" width=\"4\" height=\"20\" rx=\"2\" fill=\"#147C69\" transform=\"rotate(23 13 12)\"/><rect x=\"17\" y=\"2\" width=\"4\" height=\"20\" rx=\"2\" fill=\"#C78028\" transform=\"rotate(23 19 12)\"/></svg>","scoop":"<svg width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" xmlns=\"http://www.w3.org/2000/svg\"><rect x=\"10\" y=\"1\" width=\"4\" height=\"13\" rx=\"2\" fill=\"#C78028\"/><rect x=\"5\" y=\"9\" width=\"14\" height=\"13\" rx=\"5\" fill=\"#147C69\"/><rect x=\"8\" y=\"12\" width=\"8\" height=\"7\" rx=\"3\" fill=\"#74E4B4\"/></svg>"};
const page=figma.currentPage;
if(page.id!=='0:1'||page.children.length) return {changed:true};
await Promise.all(['Bold','Medium','ExtraBold'].map(style=>figma.loadFontAsync({family:'Montserrat',style})));
const paint=(key)=>{const h=palette[key]||key;return [{type:'SOLID',color:{r:parseInt(h.slice(0,2),16)/255,g:parseInt(h.slice(2,4),16)/255,b:parseInt(h.slice(4),16)/255}}]};
function place(n,p,x,y,w,h){p.appendChild(n); if(w)n.resize(w,h);if(!p.layoutMode||p.layoutMode==='NONE'){n.x=x;n.y=y;} return n}
function box(p,name,x,y,w,h,k,r=0,mode=null,component=false){
 const n=component?figma.createComponent():mode?figma.createAutoLayout(mode):figma.createFrame(); n.name=name; if(mode){n.layoutMode=mode;n.primaryAxisSizingMode='FIXED';n.counterAxisSizingMode='FIXED';n.counterAxisAlignItems='CENTER';n.primaryAxisAlignItems='CENTER';n.itemSpacing=8;}
 place(n,p,x,y,w,h);n.fills=k?paint(k):[];n.cornerRadius=r;n.clipsContent=false;return n;
}
function t(p,s,x,y,size,c,style='Bold'){const n=figma.createText();n.fontName={family:'Montserrat',style};n.fontSize=size;n.characters=s;n.name=s;n.fills=paint(c);return place(n,p,x,y)}
const wrap=box(page,'01    /    Sharpen a 1 KM Pencil',120,100,1552,1330,'paper',24);wrap.placeholder=true;
t(wrap,'Sharpen a 1 KM Pencil',40,29,39,'ink','ExtraBold');t(wrap,'01    /    MANUAL WORKSHOP                                    HUD   +   EQUIPMENT',948,48,14,'jade');
const shelf=box(wrap,'Components · native equivalents',40,1090,1472,201,'line',18);
t(shelf,'MONTSERRAT     /     13    16    20    28                                INSET     /     8    12    16    24                                TOUCH     /     44+',24,18,14,'ink');
const glyphs={};
Object.keys(icons).forEach((key,i)=>{const node=box(shelf,'Icon / '+key,24+43*i,60,24,24,null,0,null,true);const art=figma.createNodeFromSvg(icons[key]);place(art,node,0,0);glyphs[key]=node});
function icon(p,k,x=0,y=0){return place(glyphs[k].createInstance(),p,x,y)}
['ink','slate','jade','red','amber','brass','paper'].forEach((k,i)=>{let b=box(shelf,k,24+121*i,120,111,53,k,9,'HORIZONTAL');t(b,'#'+palette[k],0,0,13,i<4?'white':'ink')})
const btn=box(shelf,'Action / Price',354,49,116,46,'jade',11,'HORIZONTAL',true);icon(btn,'coin');let title=t(btn,'780',0,0,17,'white');let pk=btn.addComponentProperty('Price','TEXT','780'); title.componentPropertyReferences={characters:pk};
const meter=box(shelf,'Progress / stage',909,106,248,72,'ink',14,null,true);
t(meter,'11.76 m',16,9,23,'white','ExtraBold');t(meter,'30.0%',176,16,15,'amber');
box(meter,'Track',16,48,216,8,'edge',4);box(meter,'Processed',16,48,65,8,'amber',4);
for(let i=1;i<=9;i++)box(meter,'Ruler tick',16+i*21.6,48,2,4,'ink',0);
const coins=box(shelf,'Balance',497,48,107,48,'ink',12,'HORIZONTAL',true);icon(coins,'coin');t(coins,'805',0,0,18,'white');
const bag=box(shelf,'Inventory',622,48,155,48,'ink',12,null,true);icon(bag,'bag',13,10);t(bag,'288 / 576',47,8,15,'white');box(bag,'Track',47,32,94,5,'edge',3);box(bag,'Load',47,32,47,5,'mint',3);
const hand=box(shelf,'Equipped tool',1177,117,166,48,'ink',12,'HORIZONTAL',true);icon(hand,'plane');t(hand,'Hand plane',0,0,15,'white');
const cross=box(shelf,'Target',819,57,20,20,'white',10,null,true);box(cross,'Core',2,2,16,16,'ink',10);box(cross,'Contact',6,6,8,8,'mint',8);
const chip=(p,s,x,y,w,h,k,c,f)=>{const b=box(p,s,x,y,w,h,k,11,'HORIZONTAL');t(b,s,0,0,f,c);return b};
function screen(name,x,y,width,height,mobile){
 const p=box(wrap,name,x,y,width,height,mobile?'A9CFC2':'DFC097',18);
 const margin=mobile?12:20;
 const met=place(meter.createInstance(),p,margin,margin);if(mobile)met.rescale(.77);
 place(coins.createInstance(),p,width-margin-338,margin);
 place(bag.createInstance(),p,width-margin-223,margin);
 chip(p,mobile?'RU':'L  EN',width-margin-60,margin,60,48,'ink','white',15);
 place(cross.createInstance(),p,width/2-10,height/2-10);
 if(!mobile)place(hand.createInstance(),p,margin,height-68);
 if(mobile){const tool=box(p,'Рубанок',margin,78,125,40,'ink',10,'HORIZONTAL');icon(tool,'plane');t(tool,'Рубанок',0,0,14,'white')}
 const w=mobile?290:388;const action=box(p,'Stroke', (width-w)/2,height-72-margin,w,72,'ink',14,'VERTICAL');action.itemSpacing=3;
 t(action,mobile?'Проведи по этой панели':'Hold LMB and drag left or right',0,0,17,'white');
 t(action,mobile?'Двигай палец влево и вправо':'Wood   /   Collect shavings below the tip',0,0,13,'mint','Medium');
 const tr=box(action,'Swipe',0,0,w-32,4,'edge',2);box(tr,'Gesture',0,0,w*.45,4,'amber',2)
}
t(wrap,'01    /    DESKTOP     ·     880 × 500',40,107,14,'jade');screen('Desktop    /    Active stroke',40,136,880,500,false);
t(wrap,'02    /    TOUCH     ·     812 × 360',40,666,14,'jade');screen('Touch    /    Swipe pad',40,696,812,360,true);
t(wrap,'03    /    BENCH     ·     548 × 552',964,107,14,'jade');
const shop=box(wrap,'Workshop    /    Compare & buy',964,136,548,552,'ink',18);
t(shop,'Workshop',21,19,24,'paper','ExtraBold');place(coins.createInstance(),shop,368,11);chip(shop,'×',488,13,44,44,'slate','paper',26);
const body=box(shop,'Upgrade shelf',3,72,542,477,'paper',16);
t(body,'HAND PLANE',20,16,13,'red');t(body,'COLLECTION',20,286,13,'red');
const rows=[['blade','Blade depth','4 → 5   •   depth','780'],['width','Cutting width','3 → 4   •   lanes','810'],['speed','Short stroke','96 → 82   •   px','730'],['bag','Bag capacity','576 → 960   •   units','700'],['scoop','Hand scoop','144 → 288   •   per pickup','650']];
rows.forEach(([g,label,delta,cost],i)=>{const y=44+78*i+(i>2?36:0);const r=box(body,label,16,y,510,70,'white',12);icon(r,g,15,23);t(r,label+'   ·   Lv 0',52,11,17,'ink');t(r,delta,52,37,14,'gray','Medium');const b=place(btn.createInstance(),r,382,12);b.setProperties({[pk]:cost});if(Number(cost)>805)b.fills=paint('gray')});
const result=box(wrap,'Complete    /    Summary',964,728,548,328,'ink',18);t(result,'Manual stage complete',20,21,24,'paper','ExtraBold');const card=box(result,'Session stats',3,72,542,253,'paper',16);
[['Processed','16.80 m'],['Time','29:43'],['Strokes','1 526'],['Coins earned','54 000']].forEach(([name,val],i)=>{t(card,name,20,18+i*39,16,'gray','Medium');t(card,val,396,18+i*39,17,'ink')});
chip(card,'Inspect',18,183,247,52,'slate','white',17);chip(card,'Restart',277,183,247,52,'jade','white',17);
wrap.placeholder=false;
const nodes=wrap.findAll(()=>true), counts={}, fonts=new Set(), images=[];
for(const n of nodes){counts[n.type]=(counts[n.type]||0)+1;if(n.type==='TEXT')fonts.add(n.fontName.family);if(Array.isArray(n.fills)&&n.fills.some(f=>f.type==='IMAGE'))images.push([n.id,n.name,n.type,n.width,n.height])}
if(fonts.size!==1||!fonts.has('Montserrat'))throw Error('Incorrect typeface');
await wrap.screenshot({scale:.85});
return {root:wrap.id,nodes:nodes.length,counts,images,fonts:[...fonts],sections:wrap.children.map(n=>[n.id,n.name,n.width,n.height]),createdNodeIds:[wrap.id,...nodes.map(n=>n.id)]};
