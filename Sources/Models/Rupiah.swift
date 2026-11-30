import Foundation

enum Rupiah {
    static func amount(from input: String) -> Int64? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let groups = value.split(separator: ".", omittingEmptySubsequences: false)
        guard let first = groups.first, !first.isEmpty,
              groups.count == 1 || (first.count <= 3 && groups.dropFirst().allSatisfy({ $0.count == 3 })) else {
            return nil
        }
        let digits = groups.joined()
        guard digits.utf8.allSatisfy({ (48...57).contains($0) }),
              let amount = Int64(digits), amount > 0 else { return nil }
        return amount
    }

    static func formatted(_ amount: Int64) -> String {
        amount.formatted(.currency(code: "IDR").precision(.fractionLength(0)).locale(Locale(identifier: "id_ID")))
    }
}
