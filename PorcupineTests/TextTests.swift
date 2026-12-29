import XCTest
#if canImport(PorcupineCore)
@testable import PorcupineCore
#else
@testable import Porcupine
#endif

final class TextTests: XCTestCase {
    func testEveryTextExistsInBothLanguages() {
        for key in L.allCases {
            XCTAssertFalse((Texts.pt[key] ?? "").isEmpty, "Portuguese is missing \(key.rawValue)")
            XCTAssertFalse((Texts.en[key] ?? "").isEmpty, "English is missing \(key.rawValue)")
        }
    }

    func testPlaceholdersMatchBetweenLanguages() {
        func holders(_ s: String) -> [String] {
            var out: [String] = []
            var chars = Array(s)[...]
            while let i = chars.firstIndex(of: "%"), chars.index(after: i) < chars.endIndex {
                let next = chars[chars.index(after: i)]
                if next == "d" || next == "@" { out.append(String(next)) }
                chars = chars[chars.index(i, offsetBy: 2)...]
            }
            return out
        }
        for key in L.allCases {
            XCTAssertEqual(holders(Texts.pt[key] ?? ""), holders(Texts.en[key] ?? ""), key.rawValue)
        }
    }

    /// The Portuguese is European. These words belong to the Brazilian variant.
    func testPortugueseIsEuropean() {
        let brazilian: Set<String> = ["tela", "usuário", "celular", "configurações", "salvar", "você", "arquivo", "deletar",
                                      "equipe", "registro", "gerenciar", "baixar", "esporte", "mouse", "aplicativo"]
        for (key, text) in Texts.pt {
            let words = text.lowercased().split { !$0.isLetter }.map(String.init)
            for word in words {
                XCTAssertFalse(brazilian.contains(word), "\(key.rawValue) uses '\(word)'")
            }
        }
    }

    func testEveryLevelAndWorldHasAName() {
        for info in LevelCatalog.levels {
            XCTAssertNotNil(Texts.levelKeys[info.id], "no name for \(info.id)")
            XCTAssertFalse(Texts.worldName(info.world, .pt).isEmpty)
        }
    }

    func testLanguageFollowsTheDeviceOnFirstLaunch() {
        XCTAssertEqual(Language.preferred(from: ["pt-PT", "en"]), .pt)
        XCTAssertEqual(Language.preferred(from: ["pt-BR"]), .pt)
        XCTAssertEqual(Language.preferred(from: ["fr-FR", "pt-PT"]), .en)
        XCTAssertEqual(Language.preferred(from: []), .en)
    }
}
