import SwiftUI
let home = FileManager.default.homeDirectoryForCurrentUser
let folder = home.appendingPathComponent("Library/Application Support/SZUTAutoLogin")
let serviceID = "local.SZUT.AutoLogin"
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
final class Model: ObservableObject {
 @Published var active = false
 @Published var status = ""
 @Published var last = ""
 @Published var note = ""
}
struct Panel: View {
 @ObservedObject var model:Model
 var active:Bool {model.active}
 var note:String {model.note}
 func read(_ name:String)->String {
 (try? String(contentsOf:folder.appendingPathComponent(name),encoding:.utf8).trimmingCharacters(in:.whitespacesAndNewlines)) ?? "暂无记录"
 }
 func refresh(){
 model.active = ctl("print",job)
 model.status = read("status")
 model.last = read("last-login")
 }
 var body: some View {
 VStack(alignment:.leading,spacing:20){
 HStack(spacing:14){
 Image(systemName:"wifi.circle.fill").font(.system(size:52)).foregroundStyle(active ? Color.teal : Color.secondary)
 VStack(alignment:.leading){Text("SZUT 校园网").font(.title.bold());Text("中国移动 · 每 20 秒检测一次").foregroundStyle(.secondary)}
 Spacer()
 Text(active ? "自动认证已开启":"已暂停").foregroundStyle(active ? Color.green : Color.secondary)
 }
 GroupBox {
 Grid(alignment:.leading,horizontalSpacing:24,verticalSpacing:14){
 GridRow{Text("最近检测").foregroundStyle(.secondary);Text(model.status)}
 GridRow{Text("最近认证").foregroundStyle(.secondary);Text(model.last)}
 }.frame(maxWidth:.infinity,alignment:.leading).padding(10)
 }
 Text(note.isEmpty ? "关闭窗口后，后台服务会保持当前设置。" : note).font(.callout).foregroundStyle(.secondary)
 HStack{
 Button("打开记录文件夹"){NSWorkspace.shared.open(folder)}
 Spacer()
 Button(active ? "暂停自动认证":"开启自动认证"){
 let was = active
 let ok = was ? (ctl("disable",job) && ctl("bootout",job)) : (ctl("enable",job) && ctl("bootstrap",domain,home.appendingPathComponent("Library/LaunchAgents/"+serviceID+".plist").path))
 refresh()
 model.note = ok && active != was ? "" : "切换失败，请检查系统设置中的登录项。"
 }
 Button("立即检测"){model.note = ctl("kickstart",job) ? "已请求检测，请查看最近检测时间。" : "检测请求失败"}.buttonStyle(.borderedProminent).disabled(!active)
 }
 }.padding(26).frame(width:500).onAppear{refresh()}.onReceive(Timer.publish(every:4,on:.main,in:.common).autoconnect()){_ in refresh()}
 }
}
@main struct Campus: App {
 var body: some Scene {Window("SZUT 校园网认证",id:"main"){Panel(model:Model())}.windowResizability(.contentSize)}
}
