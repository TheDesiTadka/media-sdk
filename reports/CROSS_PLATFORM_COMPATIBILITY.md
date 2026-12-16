# Cross-Platform Compatibility Report

| Platform / SDK | Status | Evidence |
| --- | --- | --- |
| Dart SDK (`sdk/dart/`) | **PASS** | `dart pub get`, `dart format`, `dart analyze --fatal-infos`, `dart test` (`20/20`) on `Dart 3.14.4` |
| Python SDK (`sdk/python/`) | **PASS** | `python -m unittest discover -s sdk/python/tests -v` (`2/2` passed) on `Python 3.13.14` |
| TypeScript Consumer (`tests/interoperability/ts_conformance.ts`) | **PASS** | `node tests/interoperability/ts_conformance.ts` (`84` entries) on `Node v24.14.1` |
| Flutter Example (`examples/flutter/`) | **BLOCKED** | Pure-Dart isolation verified (`0` Flutter imports in `sdk/dart/lib/`); Flutter SDK not installed locally |
| Kotlin SDK (`sdk/kotlin/`) | **NOT_IMPLEMENTED** | Only `README.md` present; `kotlinc` not installed locally |
