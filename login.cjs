const local=require("./config.json")
const fs=require('node:fs'), run=require('node:child_process').execFileSync
process.chdir(__dirname)
const account=local.account, base='http://10.28.200.56:8080/eportal/', enc=encodeURIComponent
function command(path,args,input){return run(path,args,{encoding:'utf8',input,timeout:7500,stdio:['pipe','pipe','ignore']}).trim()}
function ip(){return command('/usr/sbin/ipconfig',['getifaddr','en0'])}
function request(url,data){
 return command('/usr/bin/curl',['-q','--noproxy','*','-fsS','--max-time','6','--max-filesize','262144','--interface','en0',...(data===undefined?[]:['--data-binary','@-']),url],data)
}
function state(msg){fs.writeFileSync('status',new Date().toLocaleString('zh-CN')+' '+msg+'\n')}
function main(){
 const addr=ip()
 if(!addr.startsWith('10.')) return
 const page=request('http://captive.apple.com/hotspot-detect.html')
 if(page.includes('<BODY>Success</BODY>')) return state('已联网，跳过认证')
 const link=page.match(/location\.href\s*=\s*['"]([^'"]+)['"]/)?.[1]
 if(!link?.startsWith(base+'index.jsp?')) return
 const q=link.split('?')[1], p=new URLSearchParams(q)
 if(p.get('ssid')!==local.ssid||p.get('wlanacname')!==local.wlanacname||p.get('mac')!==local.mac||p.get('t')!=='wireless-v2'||!p.get('wlanuserip'))return state('网络标识不匹配，未提交')
 const times=fs.existsSync('attempts')?JSON.parse(fs.readFileSync('attempts')).filter(t=>Date.now()-t<3600000):[]
 if(times.length>=2||Date.now()-times.at(-1)<180000)return state('等待重试')
 const api=base+'InterFace.do?method='
 const info=JSON.parse(request(api+'pageInfo','queryString='+enc(q)))
 if(String(info.passwordEncrypt)!=='false')return state('认证方式变化，停止提交')
 const password=command('/usr/bin/security',['find-generic-password','-a',account,'-s','local.SZUT.AutoLogin','-w'])
 if(!password||ip()!==addr)return
 const body=new URLSearchParams({userId:account,password:enc(password),service:enc('移动'),queryString:enc(q),operatorPwd:'',operatorUserId:'',validcode:'',passwordEncrypt:'false'})
 fs.writeFileSync('attempts',JSON.stringify([...times,Date.now()]))
 const res=JSON.parse(request(api+'login',body.toString()))
 if(res.result==='success'){fs.writeFileSync('attempts','[]');state('认证成功')}else state('认证未通过')
 fs.copyFileSync('status','last-login')
}
try{main()}catch{state('网络或认证服务暂不可用')}
