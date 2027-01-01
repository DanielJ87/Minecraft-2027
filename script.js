(() => {
"use strict";
const statusEl=document.getElementById("status"),loading=document.getElementById("loading"),messageEl=document.getElementById("message"),countEl=document.getElementById("blockCount");
if(!window.THREE){loading.textContent="No se pudo cargar el motor 3D. Revisá la conexión a Internet.";return;}
const scene=new THREE.Scene();scene.background=new THREE.Color(0x91c9ed);scene.fog=new THREE.Fog(0x91c9ed,18,42);
const camera=new THREE.PerspectiveCamera(70,1,.1,100);const renderer=new THREE.WebGLRenderer({antialias:false,powerPreference:"low-power"});renderer.setPixelRatio(Math.min(devicePixelRatio||1,1.5));renderer.shadowMap.enabled=false;document.getElementById("game").prepend(renderer.domElement);
scene.add(new THREE.HemisphereLight(0xffffff,0x526a3c,1.45));const sun=new THREE.DirectionalLight(0xffffff,.8);sun.position.set(8,15,6);scene.add(sun);

const mats={
    grass:new THREE.MeshLambertMaterial({color:0x65a844}),
    dirt:new THREE.MeshLambertMaterial({color:0x805332}),
    stone:new THREE.MeshLambertMaterial({color:0x858b8d}),
    wood:new THREE.MeshLambertMaterial({color:0x80502c}),
    leaf:new THREE.MeshLambertMaterial({color:0x347c35})
};

// 📦 INVENTARIO
const blockNames = ["grass", "dirt", "stone", "wood", "leaf"];
let selected = "grass";

const geo=new THREE.BoxGeometry(1,1,1),blocks=new Map(),blockMeshes=[];
let mode="break",yaw=0,pitch=.42;

// JUGADOR CON GRAVEDAD Y SALTO
const player={
    x:0,
    z:5,
    y:1,
    vy:0,
    onGround:true
};
const gravity=-0.018;
const jumpForce=0.35;

const moving={},drag=null;
const key=(x,y,z)=>x+","+y+","+z;

function updateCount(){countEl.textContent="Bloques: "+blocks.size;}
function addBlock(x,y,z,type="grass"){const k=key(x,y,z);if(blocks.has(k))return false;const mesh=new THREE.Mesh(geo,mats[type]||mats.grass);mesh.position.set(x,y,z);mesh.userData={x,y,z,type};scene.add(mesh);blocks.set(k,mesh);blockMeshes.push(mesh);updateCount();return true;}
function removeBlock(mesh){const p=mesh.userData,k=key(p.x,p.y,p.z);if(p.y===-1)return;scene.remove(mesh);blocks.delete(k);const i=blockMeshes.indexOf(mesh);if(i>=0)blockMeshes.splice(i,1);updateCount();}

for(let x=-7;x<=7;x++)for(let z=-7;z<=7;z++){const h=(Math.sin(x*.55)*Math.cos(z*.48)>.65)?1:0;for(let y=-1;y<=h;y++)addBlock(x,y,z,y===h?"grass":"dirt");}
for(const [tx,tz] of [[-4,-3],[4,2],[-2,5],[5,-4]]){for(let y=1;y<=3;y++)addBlock(tx,y,tz,"wood");for(let dx=-1;dx<=1;dx++)for(let dz=-1;dz<=1;dz++)for(let y=3;y<=4;y++)if(Math.abs(dx)+Math.abs(dz)<3)addBlock(tx+dx,y,tz+dz,"leaf");}

function resize(){const w=document.getElementById("game").clientWidth,h=document.getElementById("game").clientHeight;camera.aspect=w/h;camera.updateProjectionMatrix();renderer.setSize(w,h,false);}addEventListener("resize",resize);resize();
function cameraUpdate(){const target=new THREE.Vector3(player.x,player.y,player.z),dist=6;camera.position.set(target.x+Math.sin(yaw)*Math.cos(pitch)*dist,target.y+Math.sin(pitch)*dist,target.z+Math.cos(yaw)*Math.cos(pitch)*dist);camera.lookAt(target);}
function notify(t){messageEl.textContent=t;messageEl.classList.add("show");clearTimeout(notify.timer);notify.timer=setTimeout(()=>messageEl.classList.remove("show"),1600);}
function act(){const ray=new THREE.Raycaster();ray.setFromCamera(new THREE.Vector2(0,0),camera);const hit=ray.intersectObjects(blockMeshes,false)[0];if(!hit){notify("Apuntá a un bloque");return;}const m=hit.object;if(mode==="break"){removeBlock(m);notify("Bloque roto");}else{const n=hit.face.normal.clone().transformDirection(m.matrixWorld),p=m.position.clone().add(n),x=Math.round(p.x),y=Math.round(p.y),z=Math.round(p.z);if(Math.abs(x-player.x)<1&&Math.abs(z-player.z)<1&&y<2){notify("No podés colocarlo ahí");return;}notify(addBlock(x,y,z,selected)?"Bloque colocado":"Lugar ocupado");}}

let pointerStart=null;
renderer.domElement.addEventListener("pointerdown",e=>{pointerStart={x:e.clientX,y:e.clientY,lastX:e.clientX,lastY:e.clientY,id:e.pointerId};renderer.domElement.setPointerCapture(e.pointerId);});
renderer.domElement.addEventListener("pointermove",e=>{if(!pointerStart||pointerStart.id!==e.pointerId)return;yaw-=(e.clientX-pointerStart.lastX)*.006;pitch=Math.max(-.15,Math.min(1.05,pitch+(e.clientY-pointerStart.lastY)*.004));pointerStart.lastX=e.clientX;pointerStart.lastY=e.clientY;});
renderer.domElement.addEventListener("pointerup",e=>{if(!pointerStart)return;const moved=Math.hypot(e.clientX-pointerStart.x,e.clientY-pointerStart.y);pointerStart=null;if(moved<9)act();});
renderer.domElement.addEventListener("pointercancel",()=>pointerStart=null);

const breakBtn=document.getElementById("breakBtn"),placeBtn=document.getElementById("placeBtn");
breakBtn.onclick=()=>{mode="break";breakBtn.classList.add("active");placeBtn.classList.remove("active");};
placeBtn.onclick=()=>{mode="place";placeBtn.classList.add("active");breakBtn.classList.remove("active");};
document.getElementById("saveBtn").onclick=()=>{try{localStorage.setItem("mundoBloques2027",JSON.stringify([...blocks.values()].map(m=>m.userData)));notify("Mundo guardado en este dispositivo");}catch(e){notify("No se pudo guardar");}};

document.querySelectorAll("[data-move]").forEach(b=>{
    const d=b.dataset.move;
    b.addEventListener("pointerdown",e=>{
        e.preventDefault();
        moving[d]=true;
    });
    ["pointerup","pointercancel","pointerleave"].forEach(ev=>b.addEventListener(ev,()=>moving[d]=false));
});

addEventListener("keydown",e=>{
    const map={w:"forward",ArrowUp:"forward",s:"back",ArrowDown:"back",a:"left",ArrowLeft:"left",d:"right",ArrowRight:"right"};
    if(map[e.key])moving[map[e.key]]=true;
    if(e.key===" " && player.onGround){
        player.vy=jumpForce;
        player.onGround=false;
    }
    if(e.key===" "){e.preventDefault();act();}
});
addEventListener("keyup",e=>{
    const map={w:"forward",ArrowUp:"forward",s:"back",ArrowDown:"back",a:"left",ArrowLeft:"left",d:"right",ArrowRight:"right"};
    if(map[e.key])moving[map[e.key]]=false;
});

const jumpBtn=document.getElementById("jumpBtn");
if(jumpBtn){
    jumpBtn.addEventListener("pointerdown",()=>{
        if(player.onGround){
            player.vy=jumpForce;
            player.onGround=false;
        }
    });
}

// 📦 BOTONES DEL INVENTARIO
document.querySelectorAll(".inv-btn").forEach(btn=>{
    btn.onclick=()=>{
        selected = btn.dataset.block;
        notify("Seleccionaste: "+selected);
    };
});

function tick(){
    requestAnimationFrame(tick);
    const speed=.075,forward=(moving.forward?1:0)-(moving.back?1:0),side=(moving.right?1:0)-(moving.left?1:0);
    player.x+=(-Math.sin(yaw)*forward+Math.cos(yaw)*side)*speed;
    player.z+=(-Math.cos(yaw)*forward-Math.sin(yaw)*side)*speed;

    player.vy+=gravity;
    player.y+=player.vy;
    player.onGround=false;
    const floorKey=key(Math.round(player.x),Math.round(player.y-1),Math.round(player.z));
    if(blocks.has(floorKey)){
        player.y=Math.round(player.y);
        player.vy=0;
        player.onGround=true;
    }
    if(player.y<0){
        player.y=1;
        player.vy=0;
    }

    cameraUpdate();
    renderer.render(scene,camera);
}
cameraUpdate();tick();statusEl.textContent="Mundo listo";loading.style.display="none";
})();
