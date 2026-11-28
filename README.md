
# sebbu-minpack

A Swift wrapper around [CMINPACK](https://github.com/devernay/cminpack) for nonlinear least-squares optimization and nonlinear equation solving.

The package builds on [sebbu-cminpack](https://github.com/MarSe32m/sebbu-cminpack) and provides a type-safe Swift interface without requiring users to interact directly with C pointers or manually manage solver workspaces.

## Features

- Nonlinear least-squares optimization using the Levenberg–Marquardt algorithm.
- Nonlinear equation solving using Powell's hybrid method.
- Numerical, analytic and row-wise Jacobian evaluation.
- Modern `Span` and `MutableSpan`-based callbacks.
- Reusable solver workspaces for repeated optimization problems.
- Throwing callbacks and structured convergence diagnostics.

## Installation

Add the package to your `Package.swift` dependencies:

```swift
.package(
    url: "https://github.com/MarSe32m/sebbu-minpack.git",
    from: "0.1.0"
)
```

Add the library to your target's dependencies:

```swift
.product(name: "SebbuMinpack", package: "sebbu-minpack")
```

Requires Swift 6.3 or later.

## Usage

### Nonlinear least-squares optimization

Fit a rational decay function of the form `f(t) = A / (1 + k * t)`:

```swift
import SebbuMinpack

let times = [0.0, 0.5, 1.0, 2.0, 3.0, 4.0]
let observations = times.map { 2.5 / (1 + 0.7 * $0) }

let result = try Minpack.leastSquares(
    initialGuess: [1.0, 0.5],
    residualCount: observations.count
) { x, f in
    for i in observations.indices {
        f[i] = x[0] / (1 + x[1] * times[i]) - observations[i]
    }
}

print(result.solution)    // Approximately [2.5, 0.7]
print(result.cost)        // Approximately 0.0
print(result.isConverged)
```

### Nonlinear equation solving

Solve a system of nonlinear equations:

```swift
let result = try Minpack.solve(
    initialGuess: [1.0, 1.0]
) { x, f in
    f[0] = x[0] * x[0] + x[1] - 4
    f[1] = x[0] + x[1] * x[1] - 4
}

print(result.solution)
print(result.residualNorm)
print(result.isConverged)
```

### Supported algorithms

| CMINPACK routine | Method | Jacobian |
|---|---|---|
| `lmdif` | Levenberg–Marquardt | Numerical |
| `lmder` | Levenberg–Marquardt | Analytic |
| `lmstr` | Levenberg–Marquardt | Row-wise analytic |
| `hybrd` | Powell's hybrid method | Numerical |
| `hybrj` | Powell's hybrid method | Analytic |

Additional examples, including analytic Jacobians and reusable solver workspaces, are available in [Examples](Examples/main.swift).

## Testing

```sh
swift test
swift test -c release
```

Run the included examples with:

```sh
swift run Examples
```

## License

The Swift wrapper is licensed under the [MIT License](LICENSE).

CMINPACK is a C implementation of MINPACK, originally developed at Argonne National Laboratory. See [NOTICE](NOTICE) and [ThirdPartyNotices](ThirdPartyNotices) for attribution and dependency licensing information.
