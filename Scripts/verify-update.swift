// 用公鑰驗證更新檔的 EdDSA 簽章，和已安裝的 App 收到更新時的檢查相同。
// 用法：swift Scripts/verify-update.swift <更新檔> <簽章 base64> <公鑰 base64>
import CryptoKit
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count == 4,
      let file = try? Data(contentsOf: URL(fileURLWithPath: arguments[1])),
      let signature = Data(base64Encoded: arguments[2]),
      let keyData = Data(base64Encoded: arguments[3]),
      let key = try? Curve25519.Signing.PublicKey(rawRepresentation: keyData)
else { fail("無法讀取更新檔、簽章或公鑰。") }

guard key.isValidSignature(signature, for: file) else {
    fail("更新簽章和 Info.plist 的 SUPublicEDKey 不符：使用的私鑰不對，已安裝的 App 會拒絕這個更新。")
}
print("更新簽章驗證通過。")
