const { chromium } = require('playwright');
(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:1160,height:900},deviceScaleFactor:1});
await p.goto('file://'+__dirname+'/preview.html');
await p.addStyleTag({content:'canvas{width:auto;zoom:2}'});
await p.screenshot({path:__dirname+'/preview.png',fullPage:true});await b.close();})();
