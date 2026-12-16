<img src="Assets/Preview.png" width="128" alt="苏州工学院校园网应用图标">

# SZUT 校园网认证

[下载 Mac ARM 版](https://github.com/xiaoxiaoshibw/SZUT-Wi-Fi-connection/releases/latest)

适用于 Apple Silicon（M 系列），macOS 14 或更新版本。下载 SZUT-Mac-arm64.zip，解压后先将应用移至“应用程序”，再打开并填写账号、密码和服务商，确认风险后选择“保存并开启”。无需 Node.js。

密码存入 macOS 钥匙串，保留最近 50 次认证结果。学校门户采用 HTTP，密码可能被截获。仅在可信网络使用。此版本使用本地签名，未经 Apple 公证，系统可能阻止打开。旧版用户请先暂停旧服务，再替换应用并保存设置。

## 运行与构建

关闭窗口后，launchd 只保留 C 监听器 SZUTWatch。启动、系统唤醒或网络配置变化时等待 3 秒，再调用 Swift 应用的 --check 模式。临时网络故障时分别等待 5 秒和 12 秒再试。无定时轮询，静默掉线可点「立即检测」。暂停后可以安全移除应用。配置和记录位于 ~/Library/Application Support/SZUTAutoLogin，账号保存在本地，密码单独存于钥匙串。更换账号后原钥匙串项目仍会保留。

适配 en0、当前 SZUT 门户与无线控制器，首次成功后绑定门户返回的设备标识。网络参数变化可能导致停止认证。HTTP 标识检查不能验证服务器身份。连续失败每小时最多尝试两次。

安装 Xcode 命令行工具后在 Apple Silicon 上运行 bash build.sh。原 Node.js 版见 [旧版说明](Legacy.md)。

开发验证：构建后在网络稳定时执行 bash test.sh，模拟临时故障和手动检测。监听器只调用同一应用包内的 Swift 程序，认证记录、钥匙串及限速逻辑沿用原版。升级后请点「保存并开启」更新后台配置。
