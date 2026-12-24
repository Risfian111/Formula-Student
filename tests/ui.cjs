// Headless unit test with fake canvas and inputs. No browser required.
const vm=require('node:vm'),fs=require('node:fs'),path=require('node:path'),assert=require('node:assert');
const js=fs.readFileSync(path.join(__dirname,'../examples/Dashboard.html'),'utf8').split('<script>')[1].split('</script>')[0];
let el={};
const canvas=new Proxy({},{get(target,key){return typeof target[key]=='function'?target[key]:()=>{};}});
class Field{
 constructor(){this.value=undefined;this.clientWidth=420;this.clientHeight=215;this.options=[];}
 add(option){if(!this.options.length)this.value=option.value;this.options.push(option)}
 getContext(){return canvas}
 querySelector(){return null}
 set innerHTML(v){this.html=v;if(!v){this.options=[];this.value=undefined}}
}
const context=vm.createContext({document:{getElementById(i){return el[i]??=new Field()}},window:{devicePixelRatio:1},Option:class {constructor(label,id){this.label=label;this.value=id}},performance:{now:()=>0},requestAnimationFrame:()=>{}});
vm.runInContext(js,context);
async function run(){
 assert.equal(el.title.textContent,'Skidpad');assert.equal(el.pick.options.length,9);
 for(let m of el.pick.options){
   el.pick.value=m.value;el.pick.onchange();assert.equal(el.title.textContent,m.label);
   for(let c of el.channel.options){
     el.channel.value=c.value;el.channel.onchange();
     el.slider.value=3;el.slider.oninput();el.graph.onpointerdown({offsetX:60});
     assert(!el.legend.html.includes('NaN'));
   }
 }
 await el.file.onchange({target:{files:[{text:async()=>''}]}});
 assert(el.msg.textContent.includes('File tidak'));
 let cols='time_s x_m y_m motor_Nm pack_A pack_V soc yaw_rad roll_rad pitch_rad shaft_FL_Nm shaft_FR_Nm shaft_RL_Nm shaft_RR_Nm'.split(' ');
 let csv=cols.join(',')+'\n'+cols.map(x=>0).join(',')+'\n'+cols.map(x=>1).join(',');
 await el.file.onchange({target:{files:[{text:async()=>csv}]}});
 assert.equal(el.msg.textContent,'');assert.equal(el.pick.value,'native');
 for(const [pct,raw,actual] of [[false,79.9971,.799971],[true,.799971,.799971],[false,.8,.008],[false,0,0]]){
    let h=[...cols];if(pct)h.push('soc_pct');
    let log=h.join(',')+'\n'+[0,4].map(t=>h.map(x=>x==='soc'?raw:x==='soc_pct'?raw*100:t).join(',')).join('\n');
    await el.file.onchange({target:{files:[{text:async()=>log}]}});
    assert.equal(el.msg.textContent,'');
    assert(Math.abs(vm.runInContext('d.soc[1]',context)-actual)<1e-9);
 }
 console.log('PASS native SOC 79.9971 percent, 0.799971 fraction, low charge, zero');
 console.log('PASS: 9 events, 10 channel groups, timeline, missing and synthetic CSV. No visual browser test.');
}
run().catch(e=>{console.error(e);process.exitCode=1})
