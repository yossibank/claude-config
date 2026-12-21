import SwiftSyntax

extension LayoutFixer {
    static func split(_ source: LayoutSource) -> [LayoutEdit] {
        source.sections.filter(\.mixesTypes).compactMap { section in
            guard let node = section.node.as(ExtensionDeclSyntax.self) else {
                return nil
            }

            let members = section.members
            let head = header(of: node)
            let types = block(head, texts(of: members.filter(\.isType)))
            let values = block(head, texts(of: members.filter { !$0.isType }))

            return body(of: node, types + "\n\n" + values)
        }
    }

    static func merged(_ source: LayoutSource) -> [LayoutEdit] {
        let extensions = source.sections.filter { section in
            section.node.is(ExtensionDeclSyntax.self) && section.slot != .conformance
        }

        let groups = Dictionary(grouping: extensions, by: \.roleKey).values

        return groups.flatMap { group in
            group.contains(where: \.hasParts) ? parted(group) : joined(group)
        }
    }

    static func joined(_ group: [LayoutSection]) -> [LayoutEdit] {
        guard group.count > 1, let first = group.first?.node.as(ExtensionDeclSyntax.self) else {
            return []
        }

        let members = group.flatMap(\.members)
        let rest = group.dropFirst().map { whole($0.node) }

        return [body(of: first, block(header(of: first), texts(of: members)))] + rest
    }

    static func parted(_ group: [LayoutSection]) -> [LayoutEdit] {
        let isBlended = !LayoutSection.blended(in: group).isEmpty
        let isReversed = !LayoutSection.reversed(in: group).isEmpty

        guard
            isBlended || isReversed || group.count > 2,
            let first = group.first?.node.as(ExtensionDeclSyntax.self)
        else {
            return []
        }

        let members = group.flatMap(\.members)
        let head = header(of: first)
        let parts = block(head, texts(of: members.filter(\.isPart)))
        let actions = members.filter { !$0.isPart }
        let text = actions.isEmpty ? parts : parts + "\n\n" + block(head, texts(of: actions))

        return [body(of: first, text)] + group.dropFirst().map { whole($0.node) }
    }
}
