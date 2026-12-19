//
//  AppEnvironment.swift
//  RunProcess
//
//  Created by Haoran on 2026/10/18.
//

import Foundation

nonisolated enum AppEnvironment {

    /// 当前构建所属的 PTY 分支标识（同时写入 Info.plist 的 RunProcessBranch）。
    static let branchIdentifier = "PTY"

    /// 是否为测试构建（由 test target 的 Other Swift Flags 注入 -D RUNPROCESS_TEST）
    static var isTest: Bool {
        #if RUNPROCESS_TEST
        return true
        #else
        return false
        #endif
    }

    /// 用户数据目录名。
    /// 本分支只有正式版，不再提供 Preview / Beta 构建。
    static var appSupportFolderName: String {
        return "RunProcess-PTY"
    }
}
