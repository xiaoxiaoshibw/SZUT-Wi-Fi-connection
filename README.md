# SZUT 校园网认证 · macOS

旧版源码归档，包含 Chrome 直连启动脚本、Node.js 自动认证服务、launchd 模板、SwiftUI 管理窗口和图标生成源码。

## 恢复配置

1. 在本机创建 ~/Library/Application Support/SZUTAutoLogin 目录，将 login.cjs 和 config.example.json 放进去。把示例改名为 config.json，填写自己的学号和校园认证跳转网址中的 ssid、wlanacname、mac 参数。不要分享完整认证网址。
2. 在 macOS 钥匙串中创建密码项目，名称为 local.SZUT.AutoLogin，账户为学号。脚本使用系统 security 命令读取密码。
3. 将模板中的 __HOME__ 替换为主目录绝对路径，核对 Node.js 可执行文件路径。去掉 .template 后放入 ~/Library/LaunchAgents，重新登录系统加载。已有服务时先备份原配置，避免重复加载。
4. 可选管理界面使用 SwiftUI。用 swiftc -parse-as-library App.swift -o SZUT 编译，将可执行文件放入应用包 Contents/MacOS，Info.plist 放入 Contents。icon.swift 在项目根目录有 work 文件夹时生成图标 PNG，可转为 Contents/Resources/Campus.icns。

## 限制

默认使用 en0 和移动服务，每 20 秒检测一次。认证门户使用 HTTP，网络标识检查无法验证服务器身份，密码可能被截获。仅在可信网络且接受风险时启用。Chrome 直连窗口会绕过代理，仅用于校园认证。
