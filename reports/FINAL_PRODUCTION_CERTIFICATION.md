# Final Production Certification Report — `media-sdk`

- **Generated:** 2026-12-16T15:05:17Z
- **Verdict:** **PRODUCTION READY WITH DOCUMENTED LIMITATIONS**

## 1. Executed Certification Suites

| Check | Command | Exit | Status |
| --- | --- | --- | --- |
| `dart pub get` | `dart pub get` | `0` | **PASS** |
| `dart format --output=none --set-exit-if-changed .` | `dart format --output=none --set-exit-if-changed .` | `0` | **PASS** |
| `dart analyze --fatal-infos` | `dart analyze --fatal-infos` | `0` | **PASS** |
| `dart test -r expanded` | `dart test -r expanded` | `0` | **PASS** |
| `python tools/validate_plugins.py` | `python tools/validate_plugins.py` | `0` | **PASS** |
| `python tools/validate_registry.py` | `python tools/validate_registry.py` | `0` | **PASS** |
| `python tools/validate_configs.py` | `python tools/validate_configs.py` | `0` | **PASS** |
| `python -m unittest discover -s tests -v` | `python -m unittest discover -s tests -v` | `0` | **PASS** |
| `python -m unittest discover -s sdk/python/tests -v` | `python -m unittest discover -s sdk/python/tests -v` | `0` | **PASS** |
| `node tests/interoperability/ts_conformance.ts` | `node tests/interoperability/ts_conformance.ts` | `0` | **PASS** |
| `python tools/site_lab.py --all --fixture` | `python tools/site_lab.py --all --fixture` | `0` | **PASS** |
| `flutter analyze` | `flutter analyze` | `None` | **BLOCKED** |

## 2. Provider Classifications (75 Total: 1 Reference + 74 Migrated Mobile)

| Provider ID | Classification | Manifest | Connectivity | Extraction | Playback (Synth) | Dart CLI | Direct Mode | Live Probe |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `org.example.media.provider` | `FUNCTIONAL_WITH_LIMITATIONS` | PASS | PASS | PARTIAL | 6/6 | PASS | PASS | SKIPPED |
| `org.thedesitadka.provider.kamababa1` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.masa49` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.fsiblogxx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.masahub2` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.aagmaal` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.fry99` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.hitmaal` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.webxseries` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desibf` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.antarvasnabf` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desisex` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.ixiporn` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.masafun` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.uncutmaza` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.wowuncut` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desikahani2` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desitales2` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.indiansexstories3` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.xxxindianstories` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.xmaza` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.xnxx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.xvideos` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.aagmaal_com` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.bmaal` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.chiggywiggy` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desibabe` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desigirlxx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desimaals` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.desivideo` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.brazzpw` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.fpo` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.hello` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.hqporner` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.max` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.netfapx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.ok_porn` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.ok_xxx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.perfectgirls` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.porn4days` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornhat` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornhd4k` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornhouse` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornmz` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornstars_tube` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.sxyprn` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.watchxxxfree` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.lalamasa` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.watchoerotic` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.prmovies` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.prmovies_church` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornhub` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.xhamster` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.redtube` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.youporn` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.tube8` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.freeonestube` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.spankbang` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.tnaflix` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.empflix` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.beeg` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.youjizz` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.eporner` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.drtuber` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.nuvid` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.pornone` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.definebabe` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.three_movs` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.txxx` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.upornia` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.hdzog` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.movienerds` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.cineapse` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.masahub` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
| `org.thedesitadka.provider.livecamrips` | `CONFIG_ONLY` | PASS | PASS | SKIPPED | 6/6 | PASS | SKIPPED | SKIPPED |
