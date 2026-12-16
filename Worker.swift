import Foundation
import Security
let fm = FileManager.default
let home = fm.homeDirectoryForCurrentUser
let folder = home.appendingPathComponent("Library/Application Support/SZUTAutoLogin")
let serviceID = "local.SZUT.AutoLogin"
let providers = ["移动","电信","联通","校园网"]
func file(_ name:String)->URL { folder.appendingPathComponent(name) }
func read(_ name:String)->String { (try? String(contentsOf:file(name),encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines)) ?? "" }
func write(_ name:String,_ value:String) throws {try value.write(to:file(name),atomically:true,encoding:.utf8)}
struct Config: Codable {
 var account:String
 var provider:String
 static func load()->Config? {try? JSONDecoder().decode(Self.self,from:Data(contentsOf:file("settings.json")))}
 func save() throws {try JSONEncoder().encode(self).write(to:file("settings.json"),options:.atomic)}
}
func key(_ user:String,_ password:String = "")->String? {
 var q:[String:Any] = [kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"SZUT.Campus.v1",kSecAttrAccount as String:user]
 if !password.isEmpty {
 let data = [kSecValueData as String:Data(password.utf8)]
 let s = SecItemUpdate(q as CFDictionary,data as CFDictionary)
 if s == errSecItemNotFound {q.merge(data){_,b in b};return SecItemAdd(q as CFDictionary,nil)==errSecSuccess ? password:nil}
 return s == errSecSuccess ? password:nil
 }
 q[kSecReturnData as String]=true
 var item:CFTypeRef?
 guard SecItemCopyMatching(q as CFDictionary,&item)==errSecSuccess,let d=item as? Data else{
 if read("legacy")==user {return try? run("/usr/bin/security",["find-generic-password","-a",user,"-s",serviceID,"-w"])}
 return nil
 }
 return String(data:d,encoding:.utf8)
}
enum Failure:Error {case unavailable}
func run(_ path:String,_ args:[String],_ input:String?=nil)throws->String {
 let p=Process(), out=Pipe(), pipe=Pipe()
 p.executableURL=URL(fileURLWithPath:path);p.arguments=args;p.standardOutput=out
 if input != nil {p.standardInput=pipe}
 try p.run()
 if let input {pipe.fileHandleForWriting.write(Data(input.utf8));pipe.fileHandleForWriting.closeFile()}
 let d=out.fileHandleForReading.readDataToEndOfFile();p.waitUntilExit()
 guard p.terminationStatus==0 else{throw Failure.unavailable}
 return String(decoding:d,as:UTF8.self).trimmingCharacters(in:.newlines)
}
func request(_ url:String,_ data:String?=nil)throws->String {
 try run("/usr/bin/curl",["-q","--noproxy","*","-fsS","-m","6","--max-filesize","262144","--interface","en0"]+(data==nil ? []:["--data-binary","@-"])+[url],data)
}
func enc(_ s:String)->String {s.addingPercentEncoding(withAllowedCharacters:CharacterSet(charactersIn:"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.!~*'()"))!}
func twice(_ s:String)->String {enc(enc(s))}
let base="http://10.28.200.56:8080/eportal/"
func query(_ html:String)->String? {
 guard let a=html.range(of:base+"index.jsp?") else{return nil}
 let q=String(html[a.upperBound...].prefix{!"'\"<> \n\r".contains($0)})
 guard q.utf8.count<4096,let items=URLComponents(string:base+"?"+q)?.queryItems else{return nil}
 func val(_ k:String)->String {items.first{$0.name==k}?.value ?? ""}
 guard val("ssid")=="08f28546489c915b",val("wlanacname")=="18260f9e92a595cfde0a5ce1a4daa495",val("t")=="wireless-v2",!val("mac").isEmpty,!val("wlanuserip").isEmpty else{return nil}
 let bound=read("device")
 guard bound.isEmpty || bound==val("mac") else{return nil}
 return q
}
func check()throws->String {
 guard let c=Config.load(),providers.contains(c.provider),!c.account.isEmpty else{return "请先保存账号"}
 func ip()->String { (try? run("/usr/sbin/ipconfig",["getifaddr","en0"])) ?? "" }
 let addr=ip()
 guard addr.hasPrefix("10.") else{return "等待校园网连接"}
 let html=try request("http://captive.apple.com/hotspot-detect.html")
 if html.contains("<BODY>Success</BODY>"){return "已联网，跳过认证"}
 guard let q=query(html) else{return "未识别校园网，未提交"}
 let now=Date().timeIntervalSince1970
 let times=read("attempts-v1").split(separator:",").compactMap{Double($0)}.filter{now-$0<3600}
 guard times.count<2,now-(times.last ?? 0)>180 else{return "等待重试"}
 let api=base+"InterFace.do?method="
 func post(_ name:String,_ data:String)throws->[String:Any] {
 try JSONSerialization.jsonObject(with:Data(request(api+name,data).utf8)) as? [String:Any] ?? [:]
 }
 let info=try post("pageInfo","queryString="+enc(q))
 guard (info["passwordEncrypt"] as? String)=="false" || (info["passwordEncrypt"] as? Bool)==false else{return "认证方式变化，未提交"}
 guard let pw=key(c.account),!pw.isEmpty,ip()==addr else{return "请检查钥匙串或重新保存密码"}
 let body="userId="+twice(c.account)+"&password="+twice(pw)+"&service="+twice(c.provider)+"&queryString="+twice(q)+"&operatorPwd=&operatorUserId=&validcode=&passwordEncrypt=false"
 try write("attempts-v1",(times+[now]).map{String($0)}.joined(separator:","))
 let response=try? post("login",body)
 let ok=response?["result"] as? String=="success"
 let result=ok ? "认证成功" : (response==nil ? "认证请求失败":"认证未通过")
 if ok {try write("attempts-v1","")
 if let mac=URLComponents(string:base+"?"+q)?.queryItems?.first(where:{$0.name=="mac"})?.value {try write("device",mac)}}
 let line=stamp()+"   "+c.provider+"   "+result
 try write("last-login",line)
 try write("history",([line]+read("history").components(separatedBy:"\n")).prefix(50).joined(separator:"\n"))
 return result
}
func stamp()->String {let f=DateFormatter();f.dateFormat="yyyy-MM-dd HH:mm:ss";return f.string(from:Date())}
