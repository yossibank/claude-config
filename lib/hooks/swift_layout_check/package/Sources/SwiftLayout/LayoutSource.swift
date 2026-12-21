import Foundation
import SwiftParser
import SwiftSyntax

struct LayoutSource {
    let stem: String
    let text: String
    let tree: SourceFileSyntax
    let converter: SourceLocationConverter

    init(
        path: String,
        text: String
    ) {
        let name = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        let tree = Parser.parse(source: text)

        self.stem = name
        self.text = text
        self.tree = tree
        self.converter = SourceLocationConverter(fileName: path, tree: tree)
    }
}

extension LayoutSource {
    var hasError: Bool {
        tree.hasError
    }

    var subject: String {
        stem.split(separator: "+").first.map(String.init) ?? stem
    }

    var declaredTypes: Set<String> {
        Set(tree.statements.compactMap { $0.item.as(DeclSyntax.self)?.typeName })
    }

    var sections: [LayoutSection] {
        let declared = declaredTypes

        return tree.statements.compactMap { item in
            item.item.as(DeclSyntax.self).flatMap { LayoutSection($0, declared: declared, in: self) }
        }
    }

    static func isPreview(_ item: CodeBlockItemSyntax) -> Bool {
        let name = item.item.as(MacroExpansionDeclSyntax.self)?.macroName.text
            ?? item.item.as(MacroExpansionExprSyntax.self)?.macroName.text

        return name == "Preview"
    }

    func line(of node: some SyntaxProtocol) -> Int {
        node.startLocation(converter: converter).line
    }

    func endLine(of node: some SyntaxProtocol) -> Int {
        node.endLocation(converter: converter).line
    }

    func lineCount(of node: some SyntaxProtocol) -> Int {
        endLine(of: node) - line(of: node) + 1
    }

    func isMultiline(_ node: some SyntaxProtocol) -> Bool {
        lineCount(of: node) > 1
    }

    func hasBlankLine(before node: some SyntaxProtocol) -> Bool {
        node.leadingTrivia.contains { piece in
            if case let .newlines(count) = piece {
                return count > 1
            }

            return false
        }
    }

    func finding(
        at node: some SyntaxProtocol,
        _ message: String,
        blank: Bool? = nil
    ) -> LayoutFinding {
        let edit = blank.flatMap { blankEdit(before: node, inserts: $0) }
        return LayoutFinding(line: line(of: node), message: message, edit: edit)
    }

    func blankEdit(
        before node: some SyntaxProtocol,
        inserts: Bool
    ) -> LayoutEdit? {
        let trivia = node.leadingTrivia.description
        let start = node.position.utf8Offset

        guard trivia.allSatisfy(\.isWhitespace) else {
            return nil
        }

        if inserts {
            return LayoutEdit(start: start, end: start, text: "\n")
        }

        let indent = trivia.split(separator: "\n", omittingEmptySubsequences: false).last ?? ""
        let end = node.positionAfterSkippingLeadingTrivia.utf8Offset

        return LayoutEdit(start: start, end: end, text: "\n" + indent)
    }
}
