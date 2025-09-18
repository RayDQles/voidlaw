import Flutter
import UIKit

@UIApplicationMain
class AppDelegate: FlutterAppDelegate {

    /*
     网络权限触发机制说明：
     1. 核心目的：触发iOS系统级网络权限弹窗
     2. 触发时机：应用冷启动和从后台返回前台时
     3. 技术原理：
        - 使用Apple官方测试URL确保可靠性
        - 添加时间戳参数确保每次请求唯一
        - HEAD方法最小化网络负载
        - 严格缓存控制防止请求抑制
     4. 错误处理：最多重试2次确保触发成功
     */

    // Apple官方测试URL
    private let captiveURL = "https://www.apple.com/library/test/success.html"
    // 最大重试次数
    private let maxRetryCount = 2

    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 注册Flutter插件
        GeneratedPluginRegistrant.register(with: self)

        // 首次触发权限请求
        triggerPermissionRequest()

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }

    override func applicationWillEnterForeground(_ application: UIApplication) {
        // 应用从后台返回前台时触发
        triggerPermissionRequest()
    }

    private func triggerPermissionRequest() {
        // 使用带时间戳的URL确保每次请求唯一
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let uniqueURL = "\(captiveURL)?t=\(timestamp)"

        guard let url = URL(string: uniqueURL) else { return }

        // 创建优化请求配置
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        request.timeoutInterval = 3  // 短超时快速失败
        request.httpMethod = "HEAD"  // 最轻量级请求
        request.setValue("no-store", forHTTPHeaderField: "Cache-Control")  // 严格无缓存

        // 在后台线程执行并添加重试机制
        DispatchQueue.global(qos: .utility).async {
            self.executeRequestWithRetry(request: request, retryCount: 0)
        }
    }

    /// 带重试机制的请求执行
    private func executeRequestWithRetry(request: URLRequest, retryCount: Int) {
        let task = URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            guard let self = self else { return }

            if error != nil && retryCount < self.maxRetryCount {
                // 重试逻辑：等待指数退避时间后重试
                let delay = pow(2.0, Double(retryCount)) // 指数退避
                DispatchQueue.global().asyncAfter(deadline: .now() + delay) {
                    self.executeRequestWithRetry(request: request, retryCount: retryCount + 1)
                }
            }
        }
        task.resume()
    }
}