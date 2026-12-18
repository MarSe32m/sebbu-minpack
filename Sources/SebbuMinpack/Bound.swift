// Copyright (c) 2026 Sebastian Toivonen
// SPDX-License-Identifier: MIT

extension Minpack {
    /// An inclusive constraint on a single least-squares parameter.
    public struct Bound: Sendable, Equatable {
        public let lower: Double
        public let upper: Double

        public init(lower: Double, upper: Double) {
            self.lower = lower
            self.upper = upper
        }

        public static let unbounded = Bound(lower: -.infinity, upper: .infinity)

        public static func atLeast(_ minimum: Double) -> Self {
            Self(lower: minimum, upper: .infinity)
        }

        public static func atMost(_ maximum: Double) -> Self {
            Self(lower: -.infinity, upper: maximum)
        }

        public static func within(_ range: ClosedRange<Double>) -> Self {
            Self(lower: range.lowerBound, upper: range.upperBound)
        }

        /// The initial guess must already have this value at this index.
        public static func fixed(_ value: Double) -> Self {
            Self(lower: value, upper: value)
        }
    }
}
