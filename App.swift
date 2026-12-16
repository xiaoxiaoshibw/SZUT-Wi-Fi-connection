import SwiftUI
let domain = "gui/\(getuid())"
let job = domain + "/" + serviceID
func ctl(_ args:String...) -> Bool {
 let p = Process()
 p.executableURL = URL(fileURLWithPath:"/bin/launchctl")
 p.arguments = args
 p.standardOutput = FileHandle.nullDevice
 p.standardError = FileHandle.nullDevice
 do {try p.run();p.waitUntilExit();return p.terminationStatus == 0} catch{return false}
}
let plist=home.appendingPathComponent("Library/LaunchAgents/"+serviceID+".plist")
func start()throws {
 let args:[String:Any]=["Label":serviceID,"ProgramArguments":[Bundle.main.executableURL!.deletingLastPathComponent().appendingPathComponent("SZUTWatch").path,Bundle.main.executableURL!.path],"RunAtLoad":true,"KeepAlive":true]
 try fm.createDirectory(at:plist.deletingLastPathComponent(),withIntermediateDirectories:true)
 try PropertyListSerialization.data(fromPropertyList:args,format:.xml,options:0).write(to:plist,options:.atomic)
 _=ctl("bootout",job)
 guard ctl("enable",job),ctl("bootstrap",domain,plist.path) else{throw Failure.unavailable}
}
final class Model: ObservableObject {
 @Published var active=false
 @Published var status=""
 @Published var history=""
 @Published var note=""
 @Published var account=Config.load()?.account ?? ""
 @Published var provider=Config.load()?.provider ?? "移动"
 @Published var password=""
 @Published var consent=Config.load() != nil
 func refresh(){
 active=ctl("print",job)
 status=read("status")
 history=read("history")
 if history.isEmpty {history=read("last-login")}
 }
 func save(){
 let user=account.trimmingCharacters(in:.whitespacesAndNewlines)
 guard !user.isEmpty,consent else{note="请填写账号并确认 HTTP 风险";return}
 guard !password.isEmpty || Config.load()?.account==user else{note="新账号需要填写密码";return}
 guard key(user,password) != nil else{note="无法访问钥匙串，请重新输入密码";return}
 password=""
 do {
 try Config(account:user,provider:provider).save()
 try start()
 note="设置已保存，自动认证已开启"
 }catch{note="请检查应用位置和系统登录项权限"}
 refresh()
 }
}
struct Panel: View {
 @ObservedObject var m:Model
 var body: some View {
 VStack(alignment:.leading,spacing:15){
 HStack{
 Image(systemName:"wifi.circle.fill").font(.system(size:46)).foregroundStyle(Color.teal)
 VStack(alignment:.leading){Text("SZUT 校园网").font(.title.bold());Text("唤醒或网络变化时检测").foregroundStyle(.secondary)}
 Spacer()
 Text(m.active ? "● 自动认证已开启":"已暂停").foregroundStyle(m.active ? Color.green : Color.secondary)
 }
 GroupBox {
 Grid(alignment:.leading,horizontalSpacing:20,verticalSpacing:12){
 GridRow{Text("账号");TextField("校园网账号",text:$m.account)}
 GridRow{Text("密码");SecureField("已保存时留空可沿用原密码",text:$m.password)}
 GridRow{Text("服务商");Picker("",selection:$m.provider){ForEach(providers,id:\.self){Text($0)}}.labelsHidden().pickerStyle(.segmented)}
 }.textFieldStyle(.roundedBorder).padding(10)
 }
 Toggle("允许通过 HTTP 提交密码，存在被截获风险（停止请点暂停）",isOn:$m.consent).disabled(m.active).font(.callout)
 HStack{
 Text(m.note).foregroundStyle(.secondary).font(.callout)
 Spacer()
 Button("保存并开启",action:m.save).disabled(!m.consent).buttonStyle(.borderedProminent)
 }
 Divider()
 Text(m.status.isEmpty ? "等待检测":m.status).monospacedDigit()
 Text("认证记录").font(.headline)
 ScrollView{Text(m.history.isEmpty ? "暂无认证记录":m.history).monospacedDigit().lineSpacing(6).frame(maxWidth:.infinity,alignment:.leading).textSelection(.enabled)}.frame(height:94)
 HStack{
 Button("打开记录文件夹"){NSWorkspace.shared.open(folder)}
 Spacer()
 Button(m.active ? "暂停自动认证":"恢复自动认证"){
 if m.active {_=ctl("disable",job);_=ctl("bootout",job);m.note=""}
 else if Config.load() != nil && m.consent {do{try start();m.note=""}catch{m.note="启动失败"}}else{m.note="请先保存设置"}
 m.refresh()
 }
 Button("立即检测"){m.note=ctl("kill","SIGUSR1",job) ? "已请求检测":"检测失败"}.disabled(!m.active)
 }
 }.padding(24).frame(width:530).onAppear{m.refresh()}.onReceive(Timer.publish(every:5,on:.main,in:.common).autoconnect()){_ in m.refresh()}
 }
}
@main struct Campus: App {
 init(){
 try? fm.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
 if CommandLine.arguments.contains("--check"){
 let msg=(try? check()) ?? "网络或认证服务暂不可用"
 try? write("status",stamp()+"   "+(CommandLine.arguments.dropFirst(2).first ?? "检测")+" · "+msg)
 exit(["等待校园网连接","网络或认证服务暂不可用","未识别校园网，未提交"].contains(msg) ? 75:0)
 }
 }
 var body:some Scene {Window("SZUT 校园网认证",id:"main"){Panel(m:Model())}.windowResizability(.contentSize)}
}
