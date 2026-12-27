"use strict";
const assert=require("node:assert/strict"),fs=require("node:fs"),vm=require("node:vm"),path=require("node:path");
const nodes={},listeners={},copied=[];
function el(id){return nodes[id]??={id,innerHTML:"",textContent:"",value:"",open:false,classList:{add(){},remove(){},toggle(){},contains(){return false}},setAttribute(){},addEventListener(){},showModal(){this.open=true},close(){this.open=false},querySelector(){return null}}}
const window={VON_TEST_MODE:true,addEventListener:(k,f)=>listeners[k]=f,scrollTo(){}};
const location={hash:"#home"};
const document={getElementById:el,addEventListener:(k,f)=>listeners["document:"+k]=f};
const context=vm.createContext({window,location,document,Intl,Date,URL,console,setTimeout:()=>1,clearTimeout(){},navigator:{clipboard:{writeText:async text=>copied.push(text)}}});
for(const file of ["config.js","data.js","app.js"])vm.runInContext(fs.readFileSync(path.join(__dirname,file),"utf8"),context,{filename:file});
const html=()=>el("main").innerHTML;
function route(r){location.hash="#"+r;listeners.hashchange();return html()}
const count=(s,needle)=>s.split(needle).length-1;
assert.equal(count(html(),'class="tile"'),6,"six homepage navigation tiles");
assert.doesNotMatch(html(),/supplier-banner-track/,"banner only on the suppliers page");
assert.equal(count(html(),'class="tileicon"'),6);
assert.equal(count(html(),'data-icon="arrow"'),6);
assert.doesNotMatch(html(),/Choose a section to get started|Everything you need to source smarter|Explore the network/);
assert.doesNotMatch(el("nav").innerHTML,/class="nav-title">Explore/);
assert.equal(count(el("nav").innerHTML,'class="ui-icon"'),7);
assert.equal(count(route("suppliers"),'class="supplier"'),15,"fifteen supplier entries");
assert.equal(count(html(),'data-icon="lock"'),15);
assert.match(html(),/aria-label="Suppliers coming soon"/);
assert.equal(count(html(),'SUPPLIERS <span>COMING SOON</span>'),2,"continuous announcement repeats equally");
assert.match(html(),/data-action="supplier-banner-motion" aria-label="Pause banner animation"/);
assert.ok(html().indexOf('id="supplierBanner"')<html().indexOf('class="grid"'),"banner above supplier cards");
assert.equal(count(html(),'data-icon="glasses"'),1);
assert.doesNotMatch(html(),/🔒 Private access/);
assert.match(route("supplier/sunglasses"),/Sunglasses Supplier/);
assert.match(html(),/Unlock Access/);
assert.match(route("supplier/plush"),/Message Affan to purchase access to this supplier/);
assert.match(html(),/type="password"/);
assert.match(html(),/Unlock Access/);
assert.match(html(),/No supplier passwords or information/);
assert.equal(count(route("shipping"),"<details"),5);
assert.doesNotMatch(html(),/<details\b[^>]*\bopen\b/);
assert.match(html(),/Copy pickup instructions/);
assert.match(html(),/<strong>correct label<\/strong>/);
assert.match(html(),/<strong>package count and combined estimated weight<\/strong>/);
assert.doesNotMatch(html(),/\*\*/,"no raw instructional emphasis markers in shipping guide");
assert.match(html(),/exclusively for Poshmark orders/);
assert.match(route("products"),/Add Product/);
assert.match(html(),/Community product ratings/);
assert.match(html(),/Access code required to contribute/);
assert.match(html(),/Unlock posting/);
listeners["document:click"]({target:{closest:()=>({dataset:{action:"account"}})},preventDefault(){}});
assert.match(el("modalBody").innerHTML,/Sign in with Google/);
assert.match(el("modalBody").innerHTML,/data-action="google-signin" disabled/);
assert.match(el("modalBody").innerHTML,/Sign-in is temporarily unavailable/);
assert.equal(window.VON_TEST.googleOAuthOptions("https://red-winged-king.github.io/von-network/?old=1#products").options.redirectTo,"https://red-winged-king.github.io/von-network/");
assert.equal(window.VON_TEST.googleOAuthOptions("https://red-winged-king.github.io/von-network/").provider,"google");
assert.match(html(),/No products yet/);
assert.match(html(),/Search products/);
listeners["document:click"]({target:{closest:()=>({dataset:{action:"product-form"}})},preventDefault(){}});
assert.match(el("modalBody").innerHTML,/Product name \(required\)/);
assert.match(el("modalBody").innerHTML,/type="file" multiple/);
assert.match(el("modalBody").innerHTML,/Preview only/);
assert.match(el("modalBody").innerHTML,/Save product/);
assert.equal(count(route("calendar"),'class="month"'),12);
assert.doesNotMatch(html(),/class="month-sub"/);
assert.equal(count(html(),"<details"),5);
assert.doesNotMatch(html(),/<details\b[^>]*\bopen\b/);
assert.match(route("month/12"),/Christmas/);
assert.equal(count(route("websites"),'class="website"'),33);
let d=window.VON_DATA.websites;assert.deepEqual(Array.from(d.slice(0,6),x=>x[0]),["Depop","USPS","Poshmark","ChatGPT","Stamps.com","Temu"]);
assert.match(html(),/https:\/\/www\.depop\.com/);
assert.equal(count(route("listing"),"<details"),11,"two new AI sections and all nine previous guides");
assert.equal(count(html(),'class="tileicon detail-icon"'),11);
assert.doesNotMatch(html(),/Practical ways to improve listings and conversions/);
assert.doesNotMatch(html(),/<details\b[^>]*\bopen\b/);
assert.doesNotMatch(html(),/\(when authentic\)|\(only if accurate\)/);
assert.match(html(),/AI-Optimized Product Descriptions/);
assert.match(html(),/AI-Optimized Product Thumbnails/);
assert.equal(count(html(),'class="listing-ai-prompt-text"'),2);
assert.equal(count(html(),'data-action="copy-listing-prompt"'),2);
assert.equal(count(html(),'>Open ChatGPT ↗</a>'),2);
assert.equal(count(html(),'<a href="https://chatgpt.com" target="_blank" rel="noopener noreferrer">'),2);
assert.match(html(),/900–999 characters/);
assert.match(html(),/Return only the finished, copy-ready description unless I request additional analysis\./);
assert.match(html(),/Prioritize accuracy over aesthetics whenever the two conflict\./);
assert.match(html().replace(/<\/?strong>/g,""),/include original, unedited product photos in your listing/);
assert.match(html(),/<strong>Upload all available images<\/strong>/);
assert.match(html(),/<strong>original, unedited product photos<\/strong>/);
assert.match(html(),/<strong>\*\*STRICT PRODUCT ACCURACY:\*\*<\/strong>/);
const css=fs.readFileSync(path.join(__dirname,"styles.css"),"utf8");
assert.match(css,/animation:supplier-banner-scroll 14s linear infinite/);
assert.match(css,/supplier-banner\.is-paused \.supplier-banner-track \{animation-play-state:paused\}/);
assert.match(css,/@media\(prefers-reduced-motion:reduce\)\{[\s\S]*?\.supplier-banner-track\{animation:none/);
assert.match(css,/\.listing-ai-prompt-text,\.quote,\.notice,\.panel p:not\(\.muted\),[\s\S]*?color:#fff}/);
assert.match(css,/\.tutorial-reference figcaption strong\{color:#fff;font-weight:750}/);
assert.match(html(),/More listing tips/);
assert.doesNotMatch(html().replace(/<pre[\s\S]*?<\/pre>/g,""),/\*\*/,"no raw instructional emphasis markers outside the prompts");
async function testPromptCopy(){
  for(const p of window.VON_DATA.listingAI){
    const button={dataset:{action:"copy-listing-prompt",id:p.id},textContent:p.copyLabel};
    listeners["document:click"]({target:{closest:()=>button},preventDefault(){}});
    await new Promise(resolve=>setImmediate(resolve));
    assert.equal(copied.at(-1),p.prompt,"entire prompt copied exactly");
    assert.equal(button.textContent,"Copied!");
    assert.equal(el("toast").textContent,"Copied!");
  }
  assert.equal(copied.length,2);
  console.log("PASS: both complete prompts copied exactly, both Copied! confirmations, all existing section checks.");
}
testPromptCopy().catch(e=>{console.error(e);process.exitCode=1});
assert.match(route("admin"),/Administrator access required/);
const {profit,events,easter,activeMonths}=window.VON_TEST;
assert.equal(profit({purchase_price:5,estimated_resale_price:20,shipping_expenses:0,platform_fees:2}).net,13);
assert.equal(profit({purchase_price:5,estimated_resale_price:20,shipping_expenses:0}).net,null);
assert.equal(profit({purchase_price:10,estimated_resale_price:40,actual_resale_price:30,shipping_expenses:5,platform_fees:3}).net,12);
assert.equal(profit({purchase_price:10,actual_resale_price:30,shipping_expenses:5,platform_fees:3}).roi,12/18*100);
assert.equal(profit({purchase_price:0,actual_resale_price:0,shipping_expenses:0,platform_fees:0}).margin,null);
const ev=events(2026);function date(title){const x=ev.find(e=>e.title===title);return [x.month,x.day].join("-")}
assert.equal(date("Mother’s Day"),"5-10");assert.equal(date("Father’s Day"),"6-21");assert.equal(date("Thanksgiving"),"11-26");assert.equal(date("Black Friday"),"11-27");assert.equal(date("Cyber Monday"),"11-30");
assert.equal(Array.from(easter(2026)).join("-"),"4-5");
assert.equal(Array.from(easter(2027)).join("-"),"3-28");
assert.equal(events(2027).filter(x=>x.title.includes("Eid")).length,2);
assert.equal(activeMonths({year_round:true}).length,12);
assert.equal(Array.from(activeMonths({seasons:["Winter"]})).join(","),"12,1,2");
const schema=fs.readFileSync(path.join(__dirname,"schema.sql"),"utf8");
for(const table of ["products","product_reviews","favorites","seasonal_products","websites"])assert.match(schema,new RegExp("alter table public\\."+table+" enable row level security"));
assert.match(schema,/private\.von_supplier_records/);
assert.match(schema,/extensions\.crypt/);
assert.equal(count(schema,"'sunglasses'"),2,"supplier storage and unlock allowlist include sunglasses");
assert.match(schema,/pg_advisory_xact_lock/);
assert.match(schema,/private\.von_community_config enable row level security/);
assert.match(schema,/private\.von_community_members enable row level security/);
assert.match(schema,/create function public\.join_community\(access_code text\)/);
assert.match(schema,/alter policy products_insert[\s\S]{0,400}private\.community_can_contribute/);
assert.match(schema,/alter policy reviews_insert[\s\S]{0,250}private\.community_can_contribute/);
assert.match(schema,/alter policy von_image_insert[\s\S]{0,400}private\.community_can_contribute/);
assert.match(schema,/interval '15 minutes'\)>=5/);
assert.match(schema,/interval '15 minutes'\)>=30/);
assert.match(schema,/revoke all on function public\.unlock_supplier/);
assert.match(schema,/check \(year_round or cardinality\(seasons\)>0\)/);
console.log("PASS: all six navigation sections, 15 supplier categories, five shipping accordions, product form preview, 12 months, 5 seasonal sections, 33 website entries, 11 listing accordions, margin calculations, Easter and movable US holidays, lunar events, RLS schema checks.");

const tutorials=window.VON_DATA.tutorials;
assert.equal(Object.keys(tutorials).length,34);
assert.equal(Object.values(tutorials).filter(t=>t.kind==="youtube").length,29);
assert.equal(Object.values(tutorials).filter(t=>t.kind==="original").length,5);
for(const t of Object.values(tutorials)){
  const [minutes,seconds]=t.length.split(":").map(Number);
  assert.ok(minutes*60+seconds<=180);
  if(t.kind==="youtube"){
    assert.match(t.id,/^[A-Za-z0-9_-]{11}$/);
    assert.equal(t.url,"https://www.youtube.com/watch?v="+t.id);
    assert.match(t.thumbnail,/^https:\/\/i\.ytimg\.com\//);
  } else {
    for(const f of [t.file,t.thumbnail,t.thumbnail.replace(".webp","-reference.webp")])
      assert.ok(fs.statSync(path.join(__dirname,f)).size>0,f);
  }
}
const coverage=new Set();
for(const r of ["home","suppliers","shipping","products","calendar","websites","listing"]){
  const content=route(r);
  assert.match(content,/data-action="play-tutorial"/);
  assert.doesNotMatch(content,/<iframe/,"load YouTube only when selected");
  for(const m of content.matchAll(/data-action="play-tutorial" data-id="([^"]+)"/g)){
    assert.ok(tutorials[m[1]],"referenced tutorial exists");
    coverage.add(m[1]);
  }
}
assert.equal(coverage.size,Object.keys(tutorials).length,"every tutorial is accessible from a public route");
assert.equal(count(route("websites"),'data-action="play-tutorial"'),16);
function clickTutorial(id){listeners["document:click"]({target:{closest:()=>({dataset:{action:"play-tutorial",id}})},preventDefault(){}})}
clickTutorial("von-label");
assert.match(el("modalBody").innerHTML,/<video controls playsinline/);
assert.match(el("modalBody").innerHTML,/media\/label\.mp4/);
assert.match(el("modalBody").innerHTML,/Silent, with on-screen instructions/);
clickTutorial("usps-kiosk");
assert.match(el("modalBody").innerHTML,/<iframe title=/);
assert.ok(el("modalBody").innerHTML.includes("https://www.youtube-nocookie.com/embed/"+tutorials["usps-kiosk"].id));
assert.ok(el("modalBody").innerHTML.includes(tutorials["usps-kiosk"].url));
console.log("PASS: 34 reachable tutorials, 29 canonical YouTube links, all 15 bundled media files, 16 directory tutorial shortcuts, click-to-load players and fallback link.");
