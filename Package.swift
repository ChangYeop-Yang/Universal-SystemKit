// swift-tools-version: 5.9
// The swift-tools-version declares the minimum version of Swift required to build this package.

/*
 * Copyright © 2026 Universal SystemKit. All rights reserved.
 * Copyright (c) 2023 Universal SystemKit. All rights reserved.
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in
 * all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
 * THE SOFTWARE.
 */

import PackageDescription

// The configuration of a Swift package.
let package = Package(
    // The name of the Swift package.
    name: InfoPackage.PackageName,
    // The list of minimum versions for platforms supported by the package.
    platforms: [
        // macOS 10.15 (Catalina) 이상의 운영체제부터 사용이 가능합니다.
        .macOS(SupportedPlatform.MacOSVersion.v10_15),
        
        // iOS 13 이상의 운영체제부터 사용이 가능합니다.
        .iOS(SupportedPlatform.IOSVersion.v13),
        .tvOS(.v13),
        .watchOS(.v6),
        .visionOS(.v1),
    ],
    // Products define the executables and libraries a package produces, and make them visible to other packages.
    products: [
        // It is a module library related to Swift source code.
        .library(name: InfoPackage.PackageName, targets: [InfoPackage.PackageName]),
        
        // It is a module library related to Objective-C source code.
        .library(name: InfoPackage.PackageObjcName, targets: [InfoPackage.PackageObjcName])
    ],
    // The list of package dependencies.
    dependencies: [
        .package(url: RemotePackage.SwiftLog.path, from: RemotePackage.SwiftLog.from),
        .package(url: RemotePackage.SwiftHTTPTypes.path, from: RemotePackage.SwiftHTTPTypes.from),
        .package(url: RemotePackage.PLCrashReporter.path, from: RemotePackage.PLCrashReporter.from),
    ],
    // Targets are the basic building blocks of a package. A target can define a module or a test suite.
    // Targets can depend on other targets in this package, and on products in packages this package depends on.
    targets: [
        .target(name: InfoPackage.PackageName,
                dependencies: [RemotePackage.SwiftLog.target, RemotePackage.SwiftHTTPTypes.target, RemotePackage.PLCrashReporter.target],
                exclude: [
                    "Concurrency/README.md",
                    "Diagnostics/README.md",
                    "Extensions/README.md",
                    "FileSystem/README.md",
                    "MessagePorts/README.md",
                    "Network/README.md",
                    "Preferences/README.md",
                    "Processes/README.md",
                    "Protocols/README.md",
                    "README.md",
                    "System/Finder/README.md",
                    "System/README.md",
                    "System/Resources/README.md",
                    "System/Settings/README.md"
                ],
                resources: [.process("PrivacyInfo.xcprivacy")]),
        .target(name: InfoPackage.PackageObjcName,
                path: InfoPackage.PackageObjcPath, 
                exclude: ["README.md", "Cryptor/README.md"],
                sources: ["Cryptor/SKSecurity.mm"],
                publicHeadersPath: ".",
                cSettings: [
                    .headerSearchPath(".")
                ]),
        .testTarget(name: "ConcurrencyTests", dependencies: [.target(name: InfoPackage.PackageName)],
                    exclude: ["README.md"]),
        .testTarget(name: "SecurityMigrationTests", dependencies: [.target(name: InfoPackage.PackageObjcName)],
                    exclude: ["README.md"])
    ],
    // The list of Swift versions with which this package is compatible.
    swiftLanguageVersions: [.v5]
)

#if swift(>=5.6)
// Add the documentation compiler plugin if possible
package.dependencies.append(
    .package(url: RemotePackage.SwiftDocC.path, from: RemotePackage.SwiftDocC.from)
)
#endif

// MARK: - Struct
public struct InfoPackage {
    
    // MARK: String Properties
    public static let PackageName: String = "SystemKit"
    
    public static let PackageObjcName: String = "SystemKit_Objc"
    
    public static let PackageObjcPath: String = "ObjcSources"
    
    public static let platforms: [PackageDescription.Platform] = [.iOS, .macOS]
}

// MARK: - Protocol
public protocol PackageProtocol {

    var name: String { get }
    var path: String { get }
    var target: Target.Dependency { get }
}

// MARK: - Enum
public enum RemotePackage: String, CaseIterable, PackageProtocol {
    
    /// 🌎 [Swift-docc-plugin - GitHub](https://github.com/apple/swift-docc-plugin)
    case SwiftDocC = "SwiftDocCPlugin"
    
    /// 🌎 [SwiftLog - GitHub](https://github.com/apple/swift-log)
    case SwiftLog = "swift-log"
    
    /// 🌎 [Swift-HTTP-Types- GitHub](https://github.com/apple/swift-http-types)
    case SwiftHTTPTypes = "swift-http-types"
    
    /// 🌎 [PLCrashReporter - GitHub](https://github.com/microsoft/plcrashreporter)
    case PLCrashReporter = "PLCrashReporter"
    
    public var path: String {
        
        switch self {
        case .SwiftDocC:
            return "https://github.com/apple/swift-docc-plugin.git"
        case .SwiftLog:
            return "https://github.com/apple/swift-log.git"
        case .SwiftHTTPTypes:
            return "https://github.com/apple/swift-http-types.git"
        case .PLCrashReporter:
            return "https://github.com/microsoft/plcrashreporter.git"
        }
    }
    
    public var from: Version {
        
        switch self {
        case .SwiftDocC:
            // https://github.com/apple/swift-docc-plugin/releases/tag/1.3.0
            return Version(1, 3, 0)
        case .SwiftLog:
            // https://github.com/apple/swift-log/releases/tag/1.6.1
            return Version(1, 6, 1)
        case .SwiftHTTPTypes:
            // https://github.com/apple/swift-http-types/releases/tag/1.3.0
            return Version(1, 3, 0)
        case .PLCrashReporter:
            // https://github.com/microsoft/plcrashreporter/releases/tag/1.11.2
            return Version(1, 11, 2)
        }
    }
    
    public var target: Target.Dependency {
        
        switch self {
        case .SwiftDocC:
            let condition = TargetDependencyCondition.when(platforms: InfoPackage.platforms)
            return .target(name: self.name, condition: condition)
        case .SwiftLog:
            return .product(name: "Logging", package: self.name)
        case .SwiftHTTPTypes:
            let condition = TargetDependencyCondition.when(platforms: InfoPackage.platforms)
            return .product(name: "HTTPTypes", package: self.name, condition: condition)
        case .PLCrashReporter:
            let condition = TargetDependencyCondition.when(platforms: InfoPackage.platforms)
            return .product(name: "CrashReporter", package: self.name, condition: condition)
        }
    }
    
    public var name: String { return self.rawValue }
}
